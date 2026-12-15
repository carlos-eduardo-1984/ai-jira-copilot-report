*** Settings ***
Library    RequestsLibrary
Library    Collections
Library    BuiltIn

Suite Setup    Fetch Comments

*** Variables ***
${API_URL}    https://jsonplaceholder.typicode.com
${RESPONSE}    ${NONE}

*** Keywords ***
Fetch Comments
    Create Session    jsonplaceholder    ${API_URL}
    &{headers}=    Create Dictionary    Accept=application/json    User-Agent=robotframework-requests
    ${resp}=    GET On Session    jsonplaceholder    /comments    headers=${headers}    expected_status=any
    Set Suite Variable    ${RESPONSE}    ${resp}

*** Test Cases ***
TC-01 The API responds successfully
    [Tags]    AIT-3    jira:AIT-3    api    smoke
    Should Be Equal As Integers    ${RESPONSE.status_code}    200
    Should Contain    ${RESPONSE.headers}[Content-Type]    application/json

TC-02 The response has the expected structure
    [Tags]    AIT-3    jira:AIT-3    api    smoke
    ${body}=    Set Variable    ${RESPONSE.json()}
    Should Not Be Empty    ${body}
    FOR    ${item}    IN    @{body}
        Dictionary Should Contain Key    ${item}    postId
        Dictionary Should Contain Key    ${item}    id
        Dictionary Should Contain Key    ${item}    name
        Dictionary Should Contain Key    ${item}    email
        Dictionary Should Contain Key    ${item}    body
    END

TC-03 The list contains the expected e-mail
    [Tags]    AIT-3    jira:AIT-3    api    smoke
    ${body}=    Set Variable    ${RESPONSE.json()}
    ${found}=    Set Variable    ${FALSE}
    FOR    ${item}    IN    @{body}
        ${email}=    Get From Dictionary    ${item}    email
        IF    '${email}' == 'Nikita@garfield.biz'
            ${found}=    Set Variable    ${TRUE}
            BREAK
        END
    END
    Should Be Equal    ${found}    ${TRUE}

TC-04 The list contains the expected number of comments
    [Tags]    AIT-3    jira:AIT-3    api    regression
    ${body}=    Set Variable    ${RESPONSE.json()}
    ${length}=    Get Length    ${body}
    Should Be Equal As Integers    ${length}    500

TC-05 A non-existent e-mail is not in the list
    [Tags]    AIT-3    jira:AIT-3    api    negative
    ${body}=    Set Variable    ${RESPONSE.json()}
    FOR    ${item}    IN    @{body}
        ${email}=    Get From Dictionary    ${item}    email
        Should Not Be Equal    ${email}    naoexiste@teste.com
    END

TC-06 The e-mail comparison is case-sensitive
    [Tags]    AIT-3    jira:AIT-3    api    negative
    ${body}=    Set Variable    ${RESPONSE.json()}
    FOR    ${item}    IN    @{body}
        ${email}=    Get From Dictionary    ${item}    email
        Should Not Be Equal    ${email}    nikita@garfield.biz
    END
