*** Settings ***
Library           Browser
Library           String
Library           Collections
Test Setup        Open Input Fields Page
Test Teardown     Close Browser

*** Variables ***
${BASE_URL}                 https://qaplayground.com/practice/input-fields
${MOVIE_INPUT}              id=movieNameInput
${MOVIE_INPUT_FALLBACK}     css=#movieNameInput
${SUBMIT_BTN}               id=submitMovieBtn
${SUBMIT_BTN_FALLBACK}      css=button[type="submit"]
${RESULT_S01}               id=result-s01
${RESULT_S01_FALLBACK}      text=You entered:
${APPEND_INPUT}             id=appendInput
${APPEND_INPUT_FALLBACK}    css=#appendInput
${RESULT_S02}               id=result-s02
${RESULT_S02_FALLBACK}      text=Current value:
${READ_INPUT}               id=readValueInput
${READ_INPUT_FALLBACK}      css=#readValueInput
${READ_BTN}                 role=button[name="Read Value"]
${RESULT_S03}               id=result-s03
${RESULT_S03_FALLBACK}      text=Value:
${CLEAR_INPUT}              id=clearInput
${CLEAR_INPUT_FALLBACK}     css=#clearInput
${RESULT_S04}               text=contains:
${DISABLED_INPUT}           id=disabledInput
${DISABLED_INPUT_FALLBACK}  css=#disabledInput
${READONLY_INPUT}           id=readonlyInput
${READONLY_INPUT_FALLBACK}  css=#readonlyInput
${MOVIE_TEXT}               Interstellar
${APPEND_INITIAL}           Avengers
${APPEND_TEXT}              ${SPACE}Endgame
${APPEND_EXPECTED}          Avengers Endgame
${READ_EXPECTED}            The Matrix
${CLEAR_INITIAL}            Inception

*** Test Cases ***
TC_001 – Text can be typed into an input field
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_001    positive    high
    ${movie}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    Fill Text    ${movie}    ${MOVIE_TEXT}
    ${value}=    Get Property    ${movie}    value
    Should Be Equal    ${value}    ${MOVIE_TEXT}

TC_002 – Submitting the typed value updates the result
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_002    positive    high
    ${movie}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    Fill Text    ${movie}    ${MOVIE_TEXT}
    ${submit}=    Resolve Selector    ${SUBMIT_BTN}    ${SUBMIT_BTN_FALLBACK}
    Click    ${submit}
    ${result}=    Resolve Selector    ${RESULT_S01}    ${RESULT_S01_FALLBACK}
    Get Text    ${result}    ==    You entered: Interstellar

TC_003 – Placeholder is replaced when text is entered
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_003    positive    medium
    ${movie}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    ${placeholder_shown}=    Evaluate JavaScript    ${movie}    (el) => el.matches(':placeholder-shown')
    Should Be Equal    ${placeholder_shown}    ${True}
    Fill Text    ${movie}    ${MOVIE_TEXT}
    ${placeholder_shown}=    Evaluate JavaScript    ${movie}    (el) => el.matches(':placeholder-shown')
    Should Be Equal    ${placeholder_shown}    ${False}

TC_004 – Text is appended to existing content
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_004    positive    high
    ${append}=    Resolve Selector    ${APPEND_INPUT}    ${APPEND_INPUT_FALLBACK}
    ${initial}=    Get Property    ${append}    value
    Should Be Equal    ${initial}    ${APPEND_INITIAL}
    Click    ${append}
    Keyboard Key    press    End
    Type Text    ${append}    ${APPEND_TEXT}    clear=${False}
    ${value}=    Get Property    ${append}    value
    Should Be Equal    ${value}    ${APPEND_EXPECTED}

TC_005 – Tab moves focus away from the field
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_005    positive    medium
    ${append}=    Resolve Selector    ${APPEND_INPUT}    ${APPEND_INPUT_FALLBACK}
    Click    ${append}
    Keyboard Key    press    End
    Type Text    ${append}    ${APPEND_TEXT}    clear=${False}
    Keyboard Key    press    Tab
    ${states}=    Get Element States    ${append}
    Should Not Contain    ${states}    focused
    ${result}=    Resolve Selector    ${RESULT_S02}    ${RESULT_S02_FALLBACK}
    Get Text    ${result}    ==    Current value: Avengers Endgame

TC_006 – Current field value can be read
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_006    positive    high
    ${read_input}=    Resolve Selector    ${READ_INPUT}    ${READ_INPUT_FALLBACK}
    ${states}=    Get Element States    ${read_input}
    Should Contain    ${states}    visible
    ${value}=    Get Property    ${read_input}    value
    Should Be Equal    ${value}    ${READ_EXPECTED}
    Click    ${READ_BTN}
    ${result}=    Resolve Selector    ${RESULT_S03}    ${RESULT_S03_FALLBACK}
    Get Text    ${result}    ==    Value: The Matrix

TC_007 – Text field can be cleared
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_007    positive    medium
    ${clear}=    Resolve Selector    ${CLEAR_INPUT}    ${CLEAR_INPUT_FALLBACK}
    ${initial}=    Get Property    ${clear}    value
    Should Be Equal    ${initial}    ${CLEAR_INITIAL}
    Click    ${clear}
    Keyboard Key    press    Control+A
    Keyboard Key    press    Backspace
    ${value}=    Get Property    ${clear}    value
    Should Be Empty    ${value}
    Keyboard Key    press    Tab
    Get Text    ${RESULT_S04}    not contains    ${CLEAR_INITIAL}

TC_008 – Disabled input rejects keyboard input
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_008    negative    high
    ${disabled}=    Resolve Selector    ${DISABLED_INPUT}    ${DISABLED_INPUT_FALLBACK}
    ${states}=    Get Element States    ${disabled}
    Should Contain    ${states}    disabled

TC_009 – Readonly input cannot be edited
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_009    negative    high
    ${readonly}=    Resolve Selector    ${READONLY_INPUT}    ${READONLY_INPUT_FALLBACK}
    ${states}=    Get Element States    ${readonly}
    Should Contain    ${states}    readonly
    Should Not Contain    ${states}    editable

TC_010 – Readonly value is still readable
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_010    positive    medium
    ${readonly}=    Resolve Selector    ${READONLY_INPUT}    ${READONLY_INPUT_FALLBACK}
    ${value}=    Get Property    ${readonly}    value
    Should Not Be Empty    ${value}

TC_011 – Field handles a long string without truncation
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_011    edge    low
    ${long_string}=    Set Variable    ${EMPTY}
    FOR    ${index}    IN RANGE    50
        ${long_string}=    Catenate    SEPARATOR=    ${long_string}    Abc123XyZ0
    END
    ${movie}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    Fill Text    ${movie}    ${long_string}
    ${value}=    Get Property    ${movie}    value
    ${length}=    Get Length    ${value}
    Should Be Equal As Integers    ${length}    500
    Should Be Equal    ${value}    ${long_string}

TC_012 – Field state resets after a page refresh
    [Tags]    jira:AIT-2    AIT-2    ui    input-fields    TC_012    edge    low
    ${movie}=    Resolve Selector    ${MOVIE_INPUT}    ${MOVIE_INPUT_FALLBACK}
    Fill Text    ${movie}    ${MOVIE_TEXT}
    ${append}=    Resolve Selector    ${APPEND_INPUT}    ${APPEND_INPUT_FALLBACK}
    Click    ${append}
    Keyboard Key    press    End
    Type Text    ${append}    ${APPEND_TEXT}    clear=${False}
    ${clear}=    Resolve Selector    ${CLEAR_INPUT}    ${CLEAR_INPUT_FALLBACK}
    Fill Text    ${clear}    ${EMPTY}
    Reload
    ${movie_value}=    Get Property    ${movie}    value
    Should Be Empty    ${movie_value}
    ${append_value}=    Get Property    ${append}    value
    Should Be Equal    ${append_value}    ${APPEND_INITIAL}
    ${clear_value}=    Get Property    ${clear}    value
    Should Be Equal    ${clear_value}    ${CLEAR_INITIAL}

*** Keywords ***
Open Input Fields Page
    New Browser    chromium    headless=True
    New Context
    New Page    %{TEST_BASE_URL}

Resolve Selector
    [Arguments]    ${primary}    ${fallback}
    ${count}=    Get Element Count    ${primary}
    IF    ${count} > 0
        RETURN    ${primary}
    END
    ${fallback_count}=    Get Element Count    ${fallback}
    IF    ${fallback_count} == 0
        Fail    Neither selector resolved: ${primary} or ${fallback}
    END
    RETURN    ${fallback}
