*** Settings ***
Library           RequestsLibrary
Library           Collections
Library           BuiltIn
Suite Setup       Initialize API

*** Variables ***
${API_URL}        https://jsonplaceholder.typicode.com
${EXPECTED_EMAIL}    Nikita@garfield.biz
${MISSING_EMAIL}    naoexiste@teste.com
${WRONG_CASE_EMAIL}    nikita@garfield.biz

*** Test Cases ***
TC-01 The API responds successfully
    [Tags]    jira:AIT-3    AIT-3    api    smoke
    Should Be Equal As Integers    ${COMMENTS_RESPONSE.status_code}    200
    ${content_type}=    Get From Dictionary    ${COMMENTS_RESPONSE.headers}    Content-Type
    Should Contain    ${content_type}    application/json

TC-02 The response has the expected structure
    [Tags]    jira:AIT-3    AIT-3    api    smoke
    ${comments}=    Get Comments
    Should Not Be Empty    ${comments}
    ${required_fields}=    Create List    postId    id    name    email    body
    FOR    ${item}    IN    @{comments}
        FOR    ${field}    IN    @{required_fields}
            Dictionary Should Contain Key    ${item}    ${field}
        END
    END

TC-03 The list contains the expected e-mail
    [Tags]    jira:AIT-3    AIT-3    api    smoke
    ${emails}=    Get Comment Emails
    Should Contain    ${emails}    ${EXPECTED_EMAIL}

TC-04 The list contains the expected number of comments
    [Tags]    jira:AIT-3    AIT-3    api    regression
    ${comments}=    Get Comments
    Length Should Be    ${comments}    500

TC-05 A non-existent e-mail is not in the list
    [Tags]    jira:AIT-3    AIT-3    api    negative
    ${emails}=    Get Comment Emails
    Should Not Contain    ${emails}    ${MISSING_EMAIL}

TC-06 The e-mail comparison is case-sensitive
    [Tags]    jira:AIT-3    AIT-3    api    negative
    ${emails}=    Get Comment Emails
    Should Not Contain    ${emails}    ${WRONG_CASE_EMAIL}

*** Keywords ***
Initialize API
    Create Session    jsonplaceholder    ${API_URL}
    &{headers}=    Create Dictionary    Accept=application/json
    ${response}=    GET On Session    jsonplaceholder    /comments    expected_status=any    headers=${headers}    timeout=30
    IF    ${response.status_code} == 403
        Set To Dictionary    ${headers}    User-Agent=robotframework-requests
        ${response}=    GET On Session    jsonplaceholder    /comments    expected_status=any    headers=${headers}    timeout=30
    END
    Set Suite Variable    \${COMMENTS_RESPONSE}    ${response}

Get Comments
    ${comments}=    Call Method    ${COMMENTS_RESPONSE}    json
    RETURN    ${comments}

Get Comment Emails
    ${comments}=    Get Comments
    ${emails}=    Create List
    FOR    ${item}    IN    @{comments}
        ${email}=    Get From Dictionary    ${item}    email
        Append To List    ${emails}    ${email}
    END
    RETURN    ${emails}
