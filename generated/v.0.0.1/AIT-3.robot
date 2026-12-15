*** Settings ***
Library           RequestsLibrary
Library           Collections
Library           BuiltIn
Suite Setup       Fetch Comments Once

*** Variables ***
${API_URL}        https://jsonplaceholder.typicode.com

*** Test Cases ***
TC-01 The API responds successfully
    Should Be Equal As Integers    ${COMMENTS_RESPONSE.status_code}    200
    ${content_type}=    Get From Dictionary    ${COMMENTS_RESPONSE.headers}    Content-Type
    Should Contain    ${content_type}    application/json
    [Tags]    AIT-3    jira:AIT-3    api    smoke

TC-02 The response has the expected structure
    ${comments}=    Get Comments Body
    Should Not Be Empty    ${comments}
    FOR    ${comment}    IN    @{comments}
        Dictionary Should Contain Key    ${comment}    postId
        Dictionary Should Contain Key    ${comment}    id
        Dictionary Should Contain Key    ${comment}    name
        Dictionary Should Contain Key    ${comment}    email
        Dictionary Should Contain Key    ${comment}    body
    END
    [Tags]    AIT-3    jira:AIT-3    api    smoke

TC-03 The list contains the expected e-mail
    ${emails}=    Get Comment Emails
    List Should Contain Value    ${emails}    Nikita@garfield.biz
    [Tags]    AIT-3    jira:AIT-3    api    smoke

TC-04 The list contains the expected number of comments
    ${comments}=    Get Comments Body
    ${count}=    Get Length    ${comments}
    Should Be Equal As Integers    ${count}    500
    [Tags]    AIT-3    jira:AIT-3    api    regression

TC-05 A non-existent e-mail is not in the list
    ${emails}=    Get Comment Emails
    List Should Not Contain Value    ${emails}    naoexiste@teste.com
    [Tags]    AIT-3    jira:AIT-3    api    negative

TC-06 The e-mail comparison is case-sensitive
    ${emails}=    Get Comment Emails
    List Should Not Contain Value    ${emails}    nikita@garfield.biz
    [Tags]    AIT-3    jira:AIT-3    api    negative

*** Keywords ***
Fetch Comments Once
    Create Session    jsonplaceholder    ${API_URL}
    ${headers}=    Create Dictionary    Accept=application/json    User-Agent=robotframework-requests
    ${response}=    GET On Session    jsonplaceholder    /comments    expected_status=any    timeout=30    headers=${headers}
    Set Suite Variable    ${COMMENTS_RESPONSE}    ${response}

Get Comments Body
    ${comments}=    Call Method    ${COMMENTS_RESPONSE}    json
    Should Be True    isinstance($comments, list)
    RETURN    ${comments}

Get Comment Emails
    ${comments}=    Get Comments Body
    ${emails}=    Create List
    FOR    ${comment}    IN    @{comments}
        ${email}=    Get From Dictionary    ${comment}    email
        Append To List    ${emails}    ${email}
    END
    RETURN    ${emails}
