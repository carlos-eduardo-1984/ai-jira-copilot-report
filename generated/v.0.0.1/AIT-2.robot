*** Settings ***
Library           Browser
Library           String
Library           Collections
Test Setup        Start Input Fields Page
Test Teardown     Close Browser

*** Variables ***
${BASE_URL}             https://qaplayground.com/practice/input-fields
${MOVIE_INPUT}          id=movieNameInput
${SUBMIT_BTN}           id=submitMovieBtn
${RESULT_S01}           id=result-s01
${APPEND_INPUT}         id=appendInput
${RESULT_S02}           id=result-s02
${READ_INPUT}           id=readValueInput
${READ_BTN}             id=readValueBtn
${RESULT_S03}           id=result-s03
${CLEAR_INPUT}          id=clearInput
${RESULT_S04}           id=result-s04
${DISABLED_INPUT}       id=disabledInput
${READONLY_INPUT}       id=readonlyInput
${MOVIE_TEXT}           Interstellar
${APPEND_INITIAL}       Avengers
${APPEND_TEXT}          ${SPACE}Endgame
${APPEND_EXPECTED}      Avengers Endgame
${READ_EXPECTED}        The Matrix
${CLEAR_INITIAL}        Inception
${LONG_STRING}          ${{'Abc123XyZ0' * 50}}

*** Test Cases ***
TC_001 – Text can be typed into an input field
    [Tags]    jira:AIT-2    ui    input-fields    TC_001    positive    high
    Fill Text    ${MOVIE_INPUT}    ${MOVIE_TEXT}
    ${actual}=    Get Property    ${MOVIE_INPUT}    value
    Should Be Equal    ${actual}    ${MOVIE_TEXT}

TC_002 – Submitting the typed value updates the result
    [Tags]    jira:AIT-2    ui    input-fields    TC_002    positive    high
    Fill Text    ${MOVIE_INPUT}    ${MOVIE_TEXT}
    Click    ${SUBMIT_BTN}
    ${result}=    Get Text    ${RESULT_S01}
    Should Be Equal    ${result}    You entered: ${MOVIE_TEXT}

TC_003 – Placeholder is replaced when text is entered
    [Tags]    jira:AIT-2    ui    input-fields    TC_003    positive    medium
    ${placeholder_shown}=    Evaluate JavaScript    ${MOVIE_INPUT}    (el) => el.matches(':placeholder-shown')
    Should Be True    ${placeholder_shown}
    Fill Text    ${MOVIE_INPUT}    ${MOVIE_TEXT}
    ${placeholder_shown}=    Evaluate JavaScript    ${MOVIE_INPUT}    (el) => el.matches(':placeholder-shown')
    Should Be False    ${placeholder_shown}

TC_004 – Text is appended to existing content
    [Tags]    jira:AIT-2    ui    input-fields    TC_004    positive    high
    ${initial}=    Get Property    ${APPEND_INPUT}    value
    Should Be Equal    ${initial}    ${APPEND_INITIAL}
    Click    ${APPEND_INPUT}
    Keyboard Key    press    End
    Type Text    ${APPEND_INPUT}    ${APPEND_TEXT}    clear=${False}
    ${actual}=    Get Property    ${APPEND_INPUT}    value
    Should Be Equal    ${actual}    ${APPEND_EXPECTED}

TC_005 – Tab moves focus away from the field
    [Tags]    jira:AIT-2    ui    input-fields    TC_005    positive    medium
    Click    ${APPEND_INPUT}
    Keyboard Key    press    End
    Type Text    ${APPEND_INPUT}    ${APPEND_TEXT}    clear=${False}
    Keyboard Key    press    Tab
    ${states}=    Get Element States    ${APPEND_INPUT}
    Should Not Contain    ${states}    focused
    ${result}=    Get Text    ${RESULT_S02}
    Should Be Equal    ${result}    Current value: ${APPEND_EXPECTED}

TC_006 – Current field value can be read
    [Tags]    jira:AIT-2    ui    input-fields    TC_006    positive    high
    Wait For Elements State    ${READ_INPUT}    visible
    ${value_read}=    Get Property    ${READ_INPUT}    value
    Should Be Equal    ${value_read}    ${READ_EXPECTED}
    Click    ${READ_BTN}
    ${result}=    Get Text    ${RESULT_S03}
    Should Be Equal    ${result}    Value: ${READ_EXPECTED}

TC_007 – Input value can be cleared
    [Tags]    jira:AIT-2    ui    input-fields    TC_007    positive    medium
    ${initial}=    Get Property    ${CLEAR_INPUT}    value
    Should Be Equal    ${initial}    ${CLEAR_INITIAL}
    Fill Text    ${CLEAR_INPUT}    ${EMPTY}
    Keyboard Key    press    Tab
    ${actual}=    Get Property    ${CLEAR_INPUT}    value
    Should Be Empty    ${actual}
    ${result}=    Get Text    ${RESULT_S04}
    Should Not Contain    ${result}    ${CLEAR_INITIAL}

TC_008 – Disabled input rejects keyboard input
    [Tags]    jira:AIT-2    ui    input-fields    TC_008    negative    high
    ${states}=    Get Element States    ${DISABLED_INPUT}
    Should Contain    ${states}    disabled

TC_009 – Readonly input cannot be edited
    [Tags]    jira:AIT-2    ui    input-fields    TC_009    negative    high
    ${states}=    Get Element States    ${READONLY_INPUT}
    Should Contain    ${states}    readonly
    Should Not Contain    ${states}    editable

TC_010 – Readonly value is still readable
    [Tags]    jira:AIT-2    ui    input-fields    TC_010    positive    medium
    ${value}=    Get Property    ${READONLY_INPUT}    value
    Should Not Be Empty    ${value}

TC_011 – Field handles a long string without truncation
    [Tags]    jira:AIT-2    ui    input-fields    TC_011    edge    low
    Fill Text    ${MOVIE_INPUT}    ${LONG_STRING}
    ${actual}=    Get Property    ${MOVIE_INPUT}    value
    ${length}=    Get Length    ${actual}
    Should Be Equal As Integers    ${length}    500
    Should Be Equal    ${actual}    ${LONG_STRING}

TC_012 – Field state resets after a page refresh
    [Tags]    jira:AIT-2    ui    input-fields    TC_012    edge    low
    Fill Text    ${MOVIE_INPUT}    ${MOVIE_TEXT}
    Click    ${APPEND_INPUT}
    Keyboard Key    press    End
    Type Text    ${APPEND_INPUT}    ${APPEND_TEXT}    clear=${False}
    Fill Text    ${CLEAR_INPUT}    ${EMPTY}
    Reload
    ${movie_value}=    Get Property    ${MOVIE_INPUT}    value
    Should Be Empty    ${movie_value}
    ${append_value}=    Get Property    ${APPEND_INPUT}    value
    Should Be Equal    ${append_value}    ${APPEND_INITIAL}
    ${clear_value}=    Get Property    ${CLEAR_INPUT}    value
    Should Be Equal    ${clear_value}    ${CLEAR_INITIAL}

*** Keywords ***
Start Input Fields Page
    New Browser    chromium    headless=True
    New Context
    New Page    %{TEST_BASE_URL}
