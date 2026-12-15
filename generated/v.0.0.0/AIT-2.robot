*** Settings ***
Library    Browser
Library    String
Library    Collections

Test Setup    Setup Test Environment
Test Teardown    Close Browser

*** Variables ***
${BASE_URL}          https://qaplayground.com/practice/input-fields
${MOVIE_INPUT}       css=#movieNameInput
${SUBMIT_BTN}        css=#submitMovieBtn
${RESULT_S01}        css=#result-s01
${APPEND_INPUT}      css=#appendInput
${RESULT_S02}        css=#result-s02
${READ_INPUT}        css=#readValueInput
${READ_BTN}          css=button#readValueBtn
${RESULT_S03}        css=#result-s03
${CLEAR_INPUT}       css=#clearInput
${DISABLED_INPUT}    css=#disabledInput
${READONLY_INPUT}    css=#readonlyInput
${MOVIE_TEXT}        Interstellar
${APPEND_INITIAL}    Avengers
${APPEND_TEXT}        Endgame
${APPEND_EXPECTED}   Avengers Endgame
${READ_EXPECTED}     The Matrix
${CLEAR_INITIAL}     Inception
${LONG_STRING}       ${{ 'Abc123XyZ0' * 50 }}

*** Keywords ***
Setup Test Environment
    New Browser    chromium    headless=True
    New Context
    New Page    ${BASE_URL}

*** Test Cases ***
TC_001 – Text can be typed into an input field
    [Tags]    jira:AIT-2    ui    input-fields    TC_001    positive    high
    Fill Text    ${MOVIE_INPUT}    ${MOVIE_TEXT}
    Get Property    ${MOVIE_INPUT}    value    ==    ${MOVIE_TEXT}

TC_002 – Submitting the typed value updates the result
    [Tags]    jira:AIT-2    ui    input-fields    TC_002    positive    high
    Fill Text    ${MOVIE_INPUT}    ${MOVIE_TEXT}
    Click    ${SUBMIT_BTN}
    Get Text    ${RESULT_S01}    ==    You entered: ${MOVIE_TEXT}

TC_003 – Placeholder is replaced when text is entered
    [Tags]    jira:AIT-2    ui    input-fields    TC_003    positive    medium
    ${placeholder_before}=    Evaluate JavaScript    ${MOVIE_INPUT}    (el) => el.matches(':placeholder-shown')
    Should Be True    ${placeholder_before}
    Fill Text    ${MOVIE_INPUT}    ${MOVIE_TEXT}
    ${placeholder_after}=    Evaluate JavaScript    ${MOVIE_INPUT}    (el) => el.matches(':placeholder-shown')
    Should Not Be True    ${placeholder_after}

TC_004 – Text is appended to existing content
    [Tags]    jira:AIT-2    ui    input-fields    TC_004    positive    high
    Get Property    ${APPEND_INPUT}    value    ==    ${APPEND_INITIAL}
    Click    ${APPEND_INPUT}
    Keyboard Key    press    End
    Type Text    ${APPEND_INPUT}    ${SPACE}${APPEND_TEXT}    clear=${False}
    Get Property    ${APPEND_INPUT}    value    ==    ${APPEND_EXPECTED}

TC_005 – Tab moves focus away from the field
    [Tags]    jira:AIT-2    ui    input-fields    TC_005    positive    medium
    Click    ${APPEND_INPUT}
    Keyboard Key    press    End
    Type Text    ${APPEND_INPUT}    ${SPACE}${APPEND_TEXT}    clear=${False}
    Keyboard Key    press    Tab
    Get Element States    ${APPEND_INPUT}    validate    value not in ['focused']
    Get Property    ${RESULT_S02}    textContent    ==    Current value: ${APPEND_EXPECTED}

TC_006 – Current field value can be read
    [Tags]    jira:AIT-2    ui    input-fields    TC_006    positive    high
    Get Element States    ${READ_INPUT}    validate    value == value
    ${val}=    Get Property    ${READ_INPUT}    value
    Should Be Equal    ${val}    ${READ_EXPECTED}
    Click    ${READ_BTN}
    Get Property    ${RESULT_S03}    textContent    ==    Value: ${READ_EXPECTED}

TC_008 – Disabled input rejects keyboard input
    [Tags]    jira:AIT-2    ui    input-fields    TC_008    negative    high
    Get Element States    ${DISABLED_INPUT}    contains    disabled

TC_009 – Readonly input cannot be edited
    [Tags]    jira:AIT-2    ui    input-fields    TC_009    negative    high
    Get Element States    ${READONLY_INPUT}    contains    readonly
    Get Element States    ${READONLY_INPUT}    validate    value not in ['editable']

TC_010 – Readonly value is still readable
    [Tags]    jira:AIT-2    ui    input-fields    TC_010    positive    medium
    ${val}=    Get Property    ${READONLY_INPUT}    value
    Should Not Be Empty    ${val}

TC_011 – Field handles a long string without truncation
    [Tags]    jira:AIT-2    ui    input-fields    TC_011    edge    low
    Fill Text    ${MOVIE_INPUT}    ${EMPTY}
    Fill Text    ${MOVIE_INPUT}    ${LONG_STRING}
    ${val}=    Get Property    ${MOVIE_INPUT}    value
    ${len}=    Get Length    ${val}
    Should Be Equal As Integers    ${len}    500
    Should Be Equal    ${val}    ${LONG_STRING}

TC_012 – Field state resets after a page refresh
    [Tags]    jira:AIT-2    ui    input-fields    TC_012    edge    low
    Fill Text    ${MOVIE_INPUT}    ${MOVIE_TEXT}
    Click    ${APPEND_INPUT}
    Keyboard Key    press    End
    Type Text    ${APPEND_INPUT}    ${SPACE}${APPEND_TEXT}    clear=${False}
    Fill Text    ${CLEAR_INPUT}    ${EMPTY}
    Reload
    Get Property    ${MOVIE_INPUT}    value    ==    ${EMPTY}
    Get Property    ${APPEND_INPUT}    value    ==    ${APPEND_INITIAL}
    Get Property    ${CLEAR_INPUT}    value    ==    ${CLEAR_INITIAL}
