import argparse
import html
import json
import math
import os
import re
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path
from robot.api import ExecutionResult

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'generated'
REPORT = ROOT / 'reports'
OUT.mkdir(exist_ok=True)
REPORT.mkdir(exist_ok=True)

UI_TAGS = {'ui'}
API_TAGS = {'api'}

C_PASS, C_FAIL, C_SKIP = '#22c55e', '#ef4444', '#f59e0b'
C_UI, C_API, C_OTHER = '#3b82f6', '#8b5cf6', '#94a3b8'

STALE_ARTIFACTS = ('output.xml', 'log.html', 'report.html')


def _timeout_seconds():
    try:
        return int(os.getenv('TEST_TIMEOUT_SECONDS', '300'))
    except ValueError:
        return 300


def run(suite, dest):
    dest.mkdir(parents=True, exist_ok=True)
    # CORREÇÃO: evita ler um output.xml antigo de uma execução anterior
    for name in STALE_ARTIFACTS:
        (dest / name).unlink(missing_ok=True)

    start = time.monotonic()
    try:
        p = subprocess.run(
            [sys.executable, '-m', 'robot', '--outputdir', str(dest), str(suite)],
            capture_output=True,
            text=True,
            # CORREÇÃO: no Windows o decode padrão (cp1252) pode falhar com emojis/acentos
            encoding='utf-8',
            errors='replace',
            timeout=_timeout_seconds(),
        )
        return p.returncode, round(time.monotonic() - start, 2), (p.stdout + '\n' + p.stderr)[-9000:]
    except subprocess.TimeoutExpired:
        return 124, round(time.monotonic() - start, 2), 'Execution timeout'


def _elapsed_seconds(item):
    """Compatível com RF >= 6.1 (timedelta) e versões anteriores (ms)."""
    elapsed = getattr(item, 'elapsed_time', None)
    if elapsed is not None:
        return round(elapsed.total_seconds() if hasattr(elapsed, 'total_seconds') else elapsed / 1000, 3)
    return round(getattr(item, 'elapsedtime', 0) / 1000, 3)


def _detect_suite_layer(suite_path):
    if not suite_path or not Path(suite_path).exists():
        return None
    code = Path(suite_path).read_text(encoding='utf-8', errors='ignore')
    has_ui = bool(re.search(r'(?im)^\s*Library\s+Browser\b', code))
    has_api = bool(re.search(r'(?im)^\s*Library\s+RequestsLibrary\b', code))
    if has_ui and not has_api:
        return 'ui'
    if has_api and not has_ui:
        return 'api'
    return None


def _extract_story_key(test, suite, fallback_key=''):
    for tag in getattr(test, 'tags', []):
        m = re.match(r'^jira:([A-Za-z][A-Za-z0-9_]*-[0-9]+)$', str(tag).strip(), re.I)
        if m:
            return m.group(1).upper()

    for candidate in (fallback_key, getattr(suite, 'name', '') or ''):
        # CORREÇÃO: re.I + upper(), coerente com a extração pela tag (nomes de ficheiro em minúsculas)
        m_key = re.search(r'\b([A-Za-z][A-Za-z0-9_]*-[0-9]+)\b', str(candidate))
        if m_key:
            return m_key.group(1).upper()

    return fallback_key or getattr(suite, 'name', '') or 'Sem História'


def _detect_case_layer(test, default_layer):
    tags = {str(x).lower() for x in getattr(test, 'tags', [])}
    if tags & API_TAGS:
        return 'api'
    if tags & UI_TAGS:
        return 'ui'
    if default_layer in ('api', 'ui'):
        return default_layer
    return 'other'


def _load_result(xml_path):
    """Devolve (ExecutionResult | None, erro | None). XML truncado/corrompido não derruba o relatório."""
    if not xml_path or not Path(xml_path).exists():
        return None, None
    try:
        return ExecutionResult(str(xml_path)), None
    except Exception as exc:  # noqa: BLE001
        return None, f'output.xml inválido ou incompleto: {exc}'


def collect_detailed_metrics(rows):
    total = passed = failed = skipped = 0
    suite_errors = 0
    layer = {'api': 0, 'ui': 0, 'other': 0}
    suites_data = []
    cases_data = []
    failures = []

    for r in rows:
        default_layer = _detect_suite_layer(r.get('suite_path'))
        result, load_error = _load_result(r.get('xml_path'))

        if result is None:
            # CORREÇÃO: suíte sem XML (ou XML inválido) conta como erro e é visível nos KPIs
            suite_errors += 1
            msg = load_error or r.get('error') or 'Erro antes ou durante a execução do Robot Framework.'
            suites_data.append({
                'name': r['key'],
                'total': 0,
                'passed': 0,
                'failed': 0,
                'skipped': 0,
                'rate': 0.0,
                'seconds': r['seconds'],
                'state': r['state'],
            })
            cases_data.append({
                'story': r['key'],
                'suite': r['key'],
                'name': '(Suíte sem output.xml)',
                'status': r['state'],
                'layer': (default_layer or 'other').upper(),
                'seconds': r['seconds'],
                'message': msg,
            })
            failures.append({
                'story': r['key'],
                'suite': r['key'],
                'name': '(Suíte sem output.xml)',
                'message': msg,
            })
            continue

        stats = result.statistics.total
        total += stats.total
        passed += stats.passed
        failed += stats.failed
        skipped += stats.skipped

        def collect_suites(suite):
            if suite.tests:
                s_pass = sum(1 for t in suite.tests if t.status == 'PASS')
                s_fail = sum(1 for t in suite.tests if t.status == 'FAIL')
                s_skip = sum(1 for t in suite.tests if t.status == 'SKIP')
                s_total = len(suite.tests)
                suites_data.append({
                    'name': suite.name,
                    'total': s_total,
                    'passed': s_pass,
                    'failed': s_fail,
                    'skipped': s_skip,
                    'rate': round(s_pass / s_total * 100, 1) if s_total else 0.0,
                    'seconds': _elapsed_seconds(suite),
                    'state': r['state'],
                })
                for t in suite.tests:
                    case_layer = _detect_case_layer(t, default_layer)
                    layer[case_layer] += 1

                    story_key = _extract_story_key(t, suite, r.get('key', ''))
                    case_seconds = _elapsed_seconds(t)
                    msg = (t.message or '').strip()

                    cases_data.append({
                        'story': story_key,
                        'suite': suite.name,
                        'name': t.name,
                        'status': t.status,
                        'layer': case_layer.upper(),
                        'seconds': case_seconds,
                        'message': msg,
                    })

                    if t.status == 'FAIL':
                        failures.append({
                            'story': story_key,
                            'suite': suite.name,
                            'name': t.name,
                            'message': msg,
                        })
            for child in suite.suites:
                collect_suites(child)

        collect_suites(result.suite)

    pass_rate = round((passed / total * 100), 2) if total > 0 else 0.0
    duration_sec = round(sum(r['seconds'] for r in rows), 2)

    return {
        'total': total,
        'passed': passed,
        'failed': failed,
        'skipped': skipped,
        'suite_errors': suite_errors,
        'pass_rate': pass_rate,
        'duration_sec': duration_sec,
        'api': layer['api'],
        'ui': layer['ui'],
        'other': layer['other'],
        'suites': suites_data,
        'cases': cases_data,
        'failures': failures,
    }


def donut_svg(segments, center_value, center_label, size=220):
    r, stroke, cx = 78, 30, 110
    circ = 2 * math.pi * r
    total = sum(v for _, v, _ in segments)

    circles = [
        f'<circle cx="{cx}" cy="{cx}" r="{r}" fill="none" '
        f'stroke="var(--track)" stroke-width="{stroke}"/>'
    ]
    if total > 0:
        offset = 0.0
        for label, value, color in segments:
            if value <= 0:
                continue
            length = value / total * circ
            pct = value / total * 100
            circles.append(
                f'<circle cx="{cx}" cy="{cx}" r="{r}" fill="none" stroke="{color}" '
                f'stroke-width="{stroke}" stroke-dasharray="{length:.3f} {circ - length:.3f}" '
                f'stroke-dashoffset="{-offset:.3f}" transform="rotate(-90 {cx} {cx})">'
                f'<title>{html.escape(label)}: {value} ({pct:.1f}%)</title></circle>'
            )
            offset += length

    svg = (
        f'<svg viewBox="0 0 220 220" width="{size}" height="{size}" role="img" '
        f'aria-label="{html.escape(center_label)}">'
        + ''.join(circles)
        + f'<text x="{cx}" y="{cx + 4}" text-anchor="middle" class="d-val">{html.escape(str(center_value))}</text>'
        + f'<text x="{cx}" y="{cx + 26}" text-anchor="middle" class="d-lbl">{html.escape(center_label)}</text>'
        + '</svg>'
    )

    legend = ''.join(
        f'<li><span class="dot" style="background:{color}"></span>'
        f'{html.escape(label)}<b>{value}</b></li>'
        for label, value, color in segments
    )
    return f'<div class="donut">{svg}<ul class="legend">{legend}</ul></div>'


def stacked_bar_svg(passed, failed, skipped):
    total = passed + failed + skipped
    if total == 0:
        return '<svg viewBox="0 0 100 10" class="bar" preserveAspectRatio="none"><rect width="100" height="10" fill="var(--track)"/></svg>'
    x, parts = 0.0, []
    for value, color, name in ((passed, C_PASS, 'Passou'), (failed, C_FAIL, 'Falhou'), (skipped, C_SKIP, 'Ignorado')):
        if value:
            w = value / total * 100
            parts.append(
                f'<rect x="{x:.2f}" width="{w:.2f}" height="10" fill="{color}">'
                f'<title>{name}: {value}</title></rect>'
            )
            x += w
    return f'<svg viewBox="0 0 100 10" class="bar" preserveAspectRatio="none">{"".join(parts)}</svg>'


def _status_badge(status):
    st = (status or '').upper()
    if st == 'PASS':
        return '<span class="badge badge-pass">PASS</span>'
    if st == 'SKIP':
        return '<span class="badge badge-skip">SKIP</span>'
    return f'<span class="badge badge-fail">{html.escape(st or "FAIL")}</span>'


REPORT_CSS = """
:root{--bg:#f4f6f9;--card:#fff;--text:#0f172a;--muted:#64748b;--line:#e2e8f0;--head:#1e293b;--track:#e5e7eb;--accent:#3b82f6}
@media (prefers-color-scheme:dark){:root{--bg:#0b1220;--card:#111a2e;--text:#e2e8f0;--muted:#94a3b8;--line:#22304a;--head:#1e293b;--track:#243049}}
*{box-sizing:border-box}
body{font-family:'Segoe UI',Tahoma,Geneva,Verdana,sans-serif;background:var(--bg);color:var(--text);margin:0;padding:20px}
.container{max-width:1160px;margin:auto}
h1{border-bottom:2px solid var(--accent);padding-bottom:10px}
h2{margin-top:32px}
.sub{color:var(--muted);font-size:13px;margin-top:-6px}
.kpi-grid{display:grid;grid-template-columns:repeat(4,1fr);gap:15px;margin:20px 0 30px}
.card{background:var(--card);padding:20px;border-radius:8px;box-shadow:0 2px 6px rgba(0,0,0,.08);text-align:center}
.card h3{margin:0;font-size:13px;color:var(--muted);text-transform:uppercase}
.card p{margin:10px 0 0;font-size:28px;font-weight:700}
.charts-grid{display:grid;grid-template-columns:1fr 1fr;gap:20px;margin-bottom:30px}
.chart-box{background:var(--card);padding:20px;border-radius:8px;box-shadow:0 2px 6px rgba(0,0,0,.08)}
.chart-box h3{text-align:center;margin-top:0}
.donut{display:flex;align-items:center;justify-content:center;gap:24px;flex-wrap:wrap}
.d-val{font-size:30px;font-weight:700;fill:var(--text)}
.d-lbl{font-size:12px;fill:var(--muted)}
.legend{list-style:none;margin:0;padding:0;font-size:14px}
.legend li{display:flex;align-items:center;gap:8px;margin:6px 0}
.legend b{margin-left:auto;padding-left:16px}
.dot{width:12px;height:12px;border-radius:50%;display:inline-block}
table{width:100%;border-collapse:collapse;background:var(--card);border-radius:8px;overflow:hidden;box-shadow:0 2px 6px rgba(0,0,0,.08)}
th,td{padding:11px 14px;text-align:left;border-bottom:1px solid var(--line);vertical-align:middle}
th{background:var(--head);color:#fff;font-size:13px}
th.num{text-align:right}
td.bar-cell{width:22%}
.bar{width:100%;height:12px;border-radius:6px;display:block;overflow:hidden}
.msg{color:var(--muted);font-size:12.5px;font-family:Consolas,monospace;white-space:pre-wrap;word-break:break-word}
.num{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}
.story-pill{display:inline-block;padding:2px 8px;border-radius:4px;background:rgba(59,130,246,.14);color:#2563eb;font-weight:600;font-size:12.5px}
@media (prefers-color-scheme:dark){.story-pill{color:#93c5fd}}
.badge{display:inline-block;padding:2px 8px;border-radius:999px;font-size:12px;font-weight:700}
.badge-pass{background:rgba(34,197,94,.16);color:#16a34a}
.badge-fail{background:rgba(239,68,68,.16);color:#dc2626}
.badge-skip{background:rgba(245,158,11,.18);color:#d97706}
.ok{color:#16a34a}.ko{color:#dc2626}
.note{color:var(--muted);font-size:13px;margin-top:24px}
@media (max-width:800px){.kpi-grid{grid-template-columns:repeat(2,1fr)}.charts-grid{grid-template-columns:1fr}}
"""


def generate_html_report(detailed, title, output_path):
    status_chart = donut_svg(
        [
            ('Passou', detailed['passed'], C_PASS),
            ('Falhou', detailed['failed'], C_FAIL),
            ('Ignorado', detailed['skipped'], C_SKIP),
        ],
        f"{detailed['pass_rate']}%",
        'sucesso',
    )
    layer_chart = donut_svg(
        [
            ('UI (Browser)', detailed['ui'], C_UI),
            ('API (Requests)', detailed['api'], C_API),
            ('Outros', detailed['other'], C_OTHER),
        ],
        detailed['total'],
        'testes',
    )

    case_rows = ''.join(
        f"<tr>"
        f"<td><span class='story-pill'>{html.escape(c['story'])}</span></td>"
        f"<td>{html.escape(c['name'])}</td>"
        f"<td>{_status_badge(c['status'])}</td>"
        f"<td>{html.escape(c['layer'])}</td>"
        f"<td class='num'>{c['seconds']}s</td>"
        f"<td class='msg'>{html.escape(c['message'])}</td>"
        f"</tr>"
        for c in detailed['cases']
    ) or "<tr><td colspan='6'>Nenhum caso de teste encontrado.</td></tr>"

    suite_rows = ''.join(
        f"<tr><td>{html.escape(s['name'])}</td>"
        f"<td class='num'>{s['total']}</td>"
        f"<td class='num'>{s['passed']}</td>"
        f"<td class='num'>{s['failed']}</td>"
        f"<td class='num'>{s['skipped']}</td>"
        f"<td class='bar-cell'>{stacked_bar_svg(s['passed'], s['failed'], s['skipped'])}</td>"
        f"<td class='num'>{s['rate']}%</td>"
        f"<td class='num'>{s['seconds']:.2f}s</td></tr>"
        for s in detailed['suites']
    ) or "<tr><td colspan='8'>Sem dados.</td></tr>"

    failures_html = ''
    if detailed['failures']:
        f_rows = ''.join(
            f"<tr>"
            f"<td><span class='story-pill'>{html.escape(f['story'])}</span></td>"
            f"<td>{html.escape(f['suite'])}</td>"
            f"<td>{html.escape(f['name'])}</td>"
            f"<td class='msg'>{html.escape(f['message'])}</td>"
            f"</tr>"
            for f in detailed['failures']
        )
        failures_html = (
            '<h2>Testes com falha</h2><table><thead><tr>'
            '<th>História</th><th>Suíte</th><th>Teste</th><th>Mensagem</th>'
            f'</tr></thead><tbody>{f_rows}</tbody></table>'
        )

    # CORREÇÃO: suíte que não executou nunca pode resultar em "tudo verde"
    problems = detailed['failed'] + detailed['suite_errors']
    rate_class = 'ok' if problems == 0 and detailed['total'] > 0 else 'ko'
    fail_class = 'ko' if problems > 0 else 'ok'
    generated = datetime.now().strftime('%d/%m/%Y %H:%M')

    html_content = f"""<!DOCTYPE html>
<html lang="pt-BR">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{html.escape(title)} - KPI Report</title>
    <style>{REPORT_CSS}</style>
</head>
<body>
<div class="container">
    <h1>📊 {html.escape(title)}</h1>
    <p class="sub">Gerado em {html.escape(generated)}</p>

    <div class="kpi-grid">
        <div class="card"><h3>Total de Testes</h3><p>{detailed['total']}</p></div>
        <div class="card"><h3>Taxa de Aprovação</h3><p class="{rate_class}">{detailed['pass_rate']}%</p></div>
        <div class="card"><h3>Falhas / Suítes com erro</h3><p class="{fail_class}">{detailed['failed']} / {detailed['suite_errors']}</p></div>
        <div class="card"><h3>Tempo de Execução</h3><p>{detailed['duration_sec']}s</p></div>
    </div>

    <div class="charts-grid">
        <div class="chart-box">
            <h3>Status da Execução</h3>
            {status_chart}
        </div>
        <div class="chart-box">
            <h3>Cobertura por Camada (UI vs API)</h3>
            {layer_chart}
        </div>
    </div>

    <h2>Casos de Teste por História</h2>
    <table>
        <thead>
            <tr>
                <th>História</th>
                <th>Caso de Teste</th>
                <th>Status</th>
                <th>Camada</th>
                <th class="num">Tempo</th>
                <th>Observação / Falha</th>
            </tr>
        </thead>
        <tbody>
            {case_rows}
        </tbody>
    </table>

    <h2>Detalhamento por Suíte</h2>
    <table>
        <thead>
            <tr>
                <th>Suíte</th>
                <th class="num">Total</th>
                <th class="num">Passou</th>
                <th class="num">Falhou</th>
                <th class="num">Ignorado</th>
                <th>Distribuição</th>
                <th class="num">Aprovação</th>
                <th class="num">Tempo</th>
            </tr>
        </thead>
        <tbody>
            {suite_rows}
        </tbody>
    </table>

    {failures_html}
    <p class="note">As métricas descrevem testes executados, não cobertura total de requisitos.</p>
</div>
</body>
</html>
"""
    output_path.write_text(html_content, encoding='utf-8')


def summary(rows, title, version=''):
    detailed = collect_detailed_metrics(rows)
    totals = {
        'total': detailed['total'],
        'passed': detailed['passed'],
        'failed': detailed['failed'],
        'skipped': detailed['skipped'],
        'suite_errors': detailed['suite_errors'],
    }
    seconds = detailed['duration_sec']
    rate = detailed['pass_rate']

    lines = [
        f'## 🧪 {title}',
        f"✅ PASS: **{totals['passed']}** | ❌ FAIL: **{totals['failed']}** | ⏭️ SKIP: **{totals['skipped']}** "
        f"| 💥 Suítes com erro: **{totals['suite_errors']}** | 📊 Aprovação: **{rate:.1f}%** | ⏱️ Tempo: **{seconds:.2f}s**",
        '',
        '### 🔎 Suítes executadas',
        '',
        '| Suíte | Resultado | ⏱️ Segundos |',
        '|---|---:|---:|',
    ]
    for r in rows:
        lines.append(
            f"| {r['key']} | {'✅' if r['state'] == 'PASS' else '❌'} {r['state']} | {r['seconds']:.2f} |"
        )
    lines.append('\n> 📎 *O relatório HTML completo com gráficos e casos de teste está disponível nos **Artifacts** desta execução (`quality-report.html`).*\n')
    md = '\n'.join(lines) + '\n'

    (REPORT / 'summary.md').write_text(md, encoding='utf-8')
    if os.getenv('GITHUB_STEP_SUMMARY'):
        with open(os.environ['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8') as f:
            f.write(md)

    serializable_rows = [
        {k: v for k, v in r.items() if k not in ('xml_path', 'suite_path', 'error')}
        for r in rows
    ]
    (REPORT / 'metrics.json').write_text(
        json.dumps(
            {
                'version': version,
                'totals': totals,
                'pass_rate': rate,
                'seconds': seconds,
                'layers': {'ui': detailed['ui'], 'api': detailed['api'], 'other': detailed['other']},
                'cases': detailed['cases'],
                'suites': serializable_rows,
            },
            indent=2,
            ensure_ascii=False,
        ),
        encoding='utf-8',
    )

    html_out = Path(os.environ.get('KPI_HTML_REPORT', str(REPORT / 'quality-report.html')))
    html_out.parent.mkdir(parents=True, exist_ok=True)
    generate_html_report(detailed, title, html_out)


def main(pattern, version=''):
    # A pasta de execução passa a ser generated/<version> (ex.: generated/v0.0.1)
    version = (version or '').strip()
    suites_dir = OUT / version if version else OUT

    # Segurança: impede que a versão aponte para fora de generated/ (ex.: '../x')
    if OUT.resolve() not in (suites_dir.resolve(), *suites_dir.resolve().parents):
        raise RuntimeError(f"Versão inválida: '{version}'")

    if not suites_dir.is_dir():
        raise RuntimeError(f"Pasta de suítes não encontrada: {suites_dir}")

    # só ficheiros .robot, mesmo que o padrão seja mais amplo (ex.: '*')
    suites = sorted(p for p in suites_dir.glob(pattern) if p.is_file() and p.suffix == '.robot')
    if not suites:
        raise RuntimeError(f"No matching .robot suites found in {suites_dir} for pattern '{pattern}'")

    print(f'🔎 Robot suites in {suites_dir.relative_to(ROOT)}/: ' + ', '.join(x.name for x in suites), flush=True)
    rows = []
    for suite in suites:
        # Separa os relatórios por versão para não misturar execuções de versões diferentes
        dest = (REPORT / version / suite.stem / 'run') if version else (REPORT / suite.stem / 'run')
        rc, duration, log = run(suite, dest)
        xml_path = dest / 'output.xml'
        # em timeout o XML (se existir) é incompleto e não deve entrar nas métricas
        has_xml = xml_path.exists() and rc != 124
        state = 'PASS' if rc == 0 and has_xml else 'FAILED'
        print(f'🧪 {suite.stem}: {"✅" if state == "PASS" else "❌"} {state} ⏱️ {duration:.2f}s', flush=True)
        rows.append(
            dict(
                key=suite.stem,
                seconds=duration,
                state=state,
                xml_path=xml_path if has_xml else None,
                suite_path=suite,
                error=log,
            )
        )

    title = f'Robot Framework Execution ({suites_dir.relative_to(ROOT)}/)'
    if version:
        title += f' - {version}'
    summary(rows, title, version)
    if any(r['state'] != 'PASS' for r in rows):
        sys.exit(1)


if __name__ == '__main__':
    p = argparse.ArgumentParser(description='Executa os arquivos .robot salvos em generated/<version>/')
    p.add_argument('--pattern', default='*.robot', help='Padrão de arquivos dentro de generated/<version>/ (ex.: AIT-*.robot)')
    p.add_argument('--version', default=os.getenv('RELEASE_VERSION', ''), help='Versão/release testada e nome da subpasta em generated/ (ex.: v0.0.1)')
    args = p.parse_args()
    main(args.pattern, args.version)
