*** Settings ***
Library         RequestsLibrary
Library         Collections
Suite Setup     Initialize JSONPlaceholder Session

*** Variables ***
${API_URL}              https://jsonplaceholder.typicode.com
${EXPECTED_EMAIL}       Nikita@garfield.biz
${NONEXISTENT_EMAIL}    naoexiste@teste.com
${WRONG_CASE_EMAIL}     nikita@garfield.biz

*** Test Cases ***
TC-01 The API responds successfully
    [Tags]    AIT-3    jira:AIT-3    api    smoke
    Should Be Equal As Integers    ${COMMENTS_RESPONSE.status_code}    200
    ${content_type}=    Get From Dictionary    ${COMMENTS_RESPONSE.headers}    Content-Type
    Should Contain    ${content_type}    application/json

TC-02 The response has the expected structure
    [Tags]    AIT-3    jira:AIT-3    api    smoke
    Should Not Be Empty    ${COMMENTS}
    FOR    ${item}    IN    @{COMMENTS}
        Dictionary Should Contain Key    ${item}    postId
        Dictionary Should Contain Key    ${item}    id
        Dictionary Should Contain Key    ${item}    name
        Dictionary Should Contain Key    ${item}    email
        Dictionary Should Contain Key    ${item}    body
    END

TC-03 The list contains the expected e-mail
    [Tags]    AIT-3    jira:AIT-3    api    smoke
    At Least One Item Should Have Email    ${EXPECTED_EMAIL}

TC-04 The list contains the expected number of comments
    [Tags]    AIT-3    jira:AIT-3    api    regression
    ${count}=    Get Length    ${COMMENTS}
    Should Be Equal As Integers    ${count}    500

TC-05 A non-existent e-mail is not in the list
    [Tags]    AIT-3    jira:AIT-3    api    negative
    No Item Should Have Email    ${NONEXISTENT_EMAIL}

TC-06 The e-mail comparison is case-sensitive
    [Tags]    AIT-3    jira:AIT-3    api    negative
    No Item Should Have Email    ${WRONG_CASE_EMAIL}

*** Keywords ***
Initialize JSONPlaceholder Session
    Create Session    jsonplaceholder    ${API_URL}    timeout=30
    ${headers}=    Create Dictionary    Accept=application/json    User-Agent=robotframework-requests
    ${response}=    GET On Session    jsonplaceholder    /comments    expected_status=any    headers=${headers}    timeout=30
    ${comments}=    Set Variable    ${response.json()}
    Set Suite Variable    \${COMMENTS_RESPONSE}    ${response}
    Set Suite Variable    \${COMMENTS}    ${comments}

At Least One Item Should Have Email
    [Arguments]    ${expected_email}
    ${matches}=    Create List
    FOR    ${item}    IN    @{COMMENTS}
        ${email}=    Get From Dictionary    ${item}    email
        IF    $email == $expected_email
            Append To List    ${matches}    ${item}
        END
    END
    Should Not Be Empty    ${matches}

No Item Should Have Email
    [Arguments]    ${unexpected_email}
    ${matches}=    Create List
    FOR    ${item}    IN    @{COMMENTS}
        ${email}=    Get From Dictionary    ${item}    email
        IF    $email == $unexpected_email
            Append To List    ${matches}    ${item}
        END
    END
    Should Be Empty    ${matches}
