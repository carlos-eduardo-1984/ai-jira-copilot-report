*** Settings ***
Library           Browser
Library           String
Library           Collections
Test Setup        Open Input Fields Page
Test Teardown     Close Browser

*** Variables ***
${BASE_URL}                  https://qaplayground.com/practice/input-fields
${MOVIE_TEXT}                Interstellar
${APPEND_INITIAL}            Avengers
${APPEND_TEXT}               ${SPACE}Endgame
${APPEND_EXPECTED}           Avengers Endgame
${READ_EXPECTED}             The Matrix
${CLEAR_INITIAL}             Inception
${LONG_STRING}               ${{ 'Abc123XyZ0' * 50 }}

${MOVIE_INPUT}               id=movieNameInput
${MOVIE_INPUT_FALLBACK}      css=#movieNameInput
${SUBMIT_BTN}                id=submitMovieBtn
${SUBMIT_BTN_FALLBACK}       css=button[type="submit"]
${RESULT_S01}                id=result-s01
${RESULT_S01_FALLBACK}       text=You entered:
${APPEND_INPUT}              id=appendInput
${APPEND_INPUT_FALLBACK}     css=#appendInput
${RESULT_S02}                id=result-s02
${RESULT_S02_FALLBACK}       text=Current value:
${READ_INPUT}                id=readValueInput
${READ_INPUT_FALLBACK}       css=#readValueInput
${READ_BTN}                  id=readValueBtn
${READ_BTN_FALLBACK}         role=button[name="Read Value"]
${RESULT_S03}                id=result-s03
${RESULT_S03_FALLBACK}       text=Value:
${CLEAR_INPUT}               id=clearInput
${CLEAR_INPUT_FALLBACK}      css=#clearInput
${RESULT_S04}                id=result-s04
${RESULT_S04_FALLBACK}       text=contains:
${DISABLED_INPUT}            id=disabledInput
${DISABLED_INPUT_FALLBACK}   css=#disabledInput
${READONLY_INPUT}            id=readonlyInput
${READONLY_INPUT_FALLBACK}   css=#readonlyInput

*** Test Cases ***
TC_001 – Text can be typed into an input field
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_001    positive    high
    ${movie_input}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    Fill Text    ${movie_input}    ${MOVIE_TEXT}
    ${value}=    Get Property    ${movie_input}    value
    Should Be Equal    ${value}    ${MOVIE_TEXT}

TC_002 – Submitting the typed value updates the result
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_002    positive    high
    ${movie_input}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    ${submit_btn}=    Resolve Selector    ${SUBMIT_BTN}    ${SUBMIT_BTN_FALLBACK}
    ${result_s01}=    Resolve Selector    ${RESULT_S01}    ${RESULT_S01_FALLBACK}
    Fill Text    ${movie_input}    ${MOVIE_TEXT}
    Click    ${submit_btn}
    Get Text    ${result_s01}    ==    You entered: ${MOVIE_TEXT}

TC_003 – Placeholder is replaced when text is entered
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_003    positive    medium
    ${movie_input}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    ${placeholder}=    Get Attribute    ${movie_input}    placeholder
    Should Not Be Empty    ${placeholder}
    Fill Text    ${movie_input}    ${MOVIE_TEXT}
    ${placeholder_shown}=    Evaluate JavaScript    ${movie_input}    (el) => el.matches(':placeholder-shown')
    Should Be Equal    ${placeholder_shown}    ${False}

TC_004 – Text is appended to existing content
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_004    positive    high
    ${append_input}=    Resolve Selector    ${APPEND_INPUT}    ${APPEND_INPUT_FALLBACK}
    ${initial_value}=    Get Property    ${append_input}    value
    Should Be Equal    ${initial_value}    ${APPEND_INITIAL}
    Click    ${append_input}
    Keyboard Key    press    End
    Type Text    ${append_input}    ${APPEND_TEXT}    clear=${False}
    ${value}=    Get Property    ${append_input}    value
    Should Be Equal    ${value}    ${APPEND_EXPECTED}

TC_005 – Tab moves focus away from the field
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_005    positive    medium
    ${append_input}=    Resolve Selector    ${APPEND_INPUT}    ${APPEND_INPUT_FALLBACK}
    ${result_s02}=    Resolve Selector    ${RESULT_S02}    ${RESULT_S02_FALLBACK}
    Append Endgame To Field
    Keyboard Key    press    Tab
    ${states}=    Get Element States    ${append_input}
    Should Not Contain    ${states}    focused
    Get Text    ${result_s02}    ==    Current value: ${APPEND_EXPECTED}

TC_006 – Current field value can be read
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_006    positive    high
    ${read_input}=    Resolve Selector    ${READ_INPUT}    ${READ_INPUT_FALLBACK}
    ${read_btn}=    Resolve Selector    ${READ_BTN}    ${READ_BTN_FALLBACK}
    ${result_s03}=    Resolve Selector    ${RESULT_S03}    ${RESULT_S03_FALLBACK}
    Wait For Elements State    ${read_input}    visible
    ${value_read}=    Get Property    ${read_input}    value
    Should Be Equal    ${value_read}    ${READ_EXPECTED}
    Click    ${read_btn}
    Get Text    ${result_s03}    ==    Value: ${READ_EXPECTED}

TC_007 – Clearing the field removes its value
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_007    positive    medium
    ${clear_input}=    Resolve Selector    ${CLEAR_INPUT}    ${CLEAR_INPUT_FALLBACK}
    ${result_s04}=    Resolve Selector    ${RESULT_S04}    ${RESULT_S04_FALLBACK}
    ${initial_value}=    Get Property    ${clear_input}    value
    Should Be Equal    ${initial_value}    ${CLEAR_INITIAL}
    Fill Text    ${clear_input}    ${EMPTY}
    ${value}=    Get Property    ${clear_input}    value
    Should Be Empty    ${value}
    Keyboard Key    press    Tab
    ${result_text}=    Get Text    ${result_s04}
    Should Not Contain    ${result_text}    ${CLEAR_INITIAL}

TC_008 – Disabled input rejects keyboard input
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_008    negative    high
    ${disabled_input}=    Resolve Selector    ${DISABLED_INPUT}    ${DISABLED_INPUT_FALLBACK}
    ${states}=    Get Element States    ${disabled_input}
    Should Contain    ${states}    disabled

TC_009 – Readonly input cannot be edited
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_009    negative    high
    ${readonly_input}=    Resolve Selector    ${READONLY_INPUT}    ${READONLY_INPUT_FALLBACK}
    ${states}=    Get Element States    ${readonly_input}
    Should Contain    ${states}    readonly
    Should Not Contain    ${states}    editable

TC_010 – Readonly value is still readable
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_010    positive    medium
    ${readonly_input}=    Resolve Selector    ${READONLY_INPUT}    ${READONLY_INPUT_FALLBACK}
    ${value_read}=    Get Property    ${readonly_input}    value
    Should Not Be Empty    ${value_read}

TC_011 – Field handles a long string without truncation
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_011    edge    low
    ${movie_input}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    Fill Text    ${movie_input}    ${LONG_STRING}
    ${value}=    Get Property    ${movie_input}    value
    ${length}=    Get Length    ${value}
    Should Be Equal As Integers    ${length}    500
    Should Be Equal    ${value}    ${LONG_STRING}

TC_012 – Field state resets after a page refresh
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_012    edge    low
    ${movie_input}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    ${append_input}=    Resolve Selector    ${APPEND_INPUT}    ${APPEND_INPUT_FALLBACK}
    ${clear_input}=    Resolve Selector    ${CLEAR_INPUT}    ${CLEAR_INPUT_FALLBACK}
    Fill Text    ${movie_input}    ${MOVIE_TEXT}
    Click    ${append_input}
    Keyboard Key    press    End
    Type Text    ${append_input}    ${APPEND_TEXT}    clear=${False}
    Fill Text    ${clear_input}    ${EMPTY}
    Reload
    ${movie_value}=    Get Property    ${movie_input}    value
    ${append_value}=    Get Property    ${append_input}    value
    ${clear_value}=    Get Property    ${clear_input}    value
    Should Be Empty    ${movie_value}
    Should Be Equal    ${append_value}    ${APPEND_INITIAL}
    Should Be Equal    ${clear_value}    ${CLEAR_INITIAL}

*** Keywords ***
Open Input Fields Page
    New Browser    chromium    headless=True
    New Context
    New Page    %{TEST_BASE_URL}

Resolve Selector
    [Arguments]    ${primary}    ${fallback}
    ${primary_count}=    Get Element Count    ${primary}
    IF    ${primary_count} > 0
        RETURN    ${primary}
    END
    ${fallback_count}=    Get Element Count    ${fallback}
    Should Be True    ${fallback_count} > 0    Neither selector resolved: ${primary} / ${fallback}
    RETURN    ${fallback}

Append Endgame To Field
    ${append_input}=    Resolve Selector    ${APPEND_INPUT}    ${APPEND_INPUT_FALLBACK}
    ${initial_value}=    Get Property    ${append_input}    value
    Should Be Equal    ${initial_value}    ${APPEND_INITIAL}
    Click    ${append_input}
    Keyboard Key    press    End
    Type Text    ${append_input}    ${APPEND_TEXT}    clear=${False}
