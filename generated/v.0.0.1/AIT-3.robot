*** Settings ***
Library           RequestsLibrary
Library           Collections
Library           BuiltIn
Suite Setup       Fetch Comments Once
Suite Teardown    Delete All Sessions

*** Variables ***
${API_URL}                   https://jsonplaceholder.typicode.com
${EXPECTED_EMAIL}            Nikita@garfield.biz
${NON_EXISTENT_EMAIL}        naoexiste@teste.com
${WRONG_CASE_EMAIL}          nikita@garfield.biz
${EXPECTED_COMMENT_COUNT}    500
&{REQUEST_HEADERS}           Accept=application/json    User-Agent=robotframework-requests
@{REQUIRED_FIELDS}            postId    id    name    email    body

*** Test Cases ***
TC-01 The API responds successfully
    [Tags]    AIT-3    jira:AIT-3    api    smoke
    Should Be Equal As Integers    ${COMMENTS_RESPONSE.status_code}    200
    ${content_type}=    Get From Dictionary    ${COMMENTS_RESPONSE.headers}    Content-Type
    Should Contain    ${content_type}    application/json

TC-02 The response has the expected structure
    [Tags]    AIT-3    jira:AIT-3    api    smoke
    ${body}=    Get Comments Body
    Should Be True    isinstance($body, list)
    Should Not Be Empty    ${body}
    FOR    ${item}    IN    @{body}
        FOR    ${field}    IN    @{REQUIRED_FIELDS}
            Dictionary Should Contain Key    ${item}    ${field}
        END
    END

TC-03 The list contains the expected e-mail
    [Tags]    AIT-3    jira:AIT-3    api    smoke
    ${body}=    Get Comments Body
    ${found}=    Set Variable    ${False}
    FOR    ${item}    IN    @{body}
        ${email}=    Get From Dictionary    ${item}    email
        IF    $email == $EXPECTED_EMAIL
            ${found}=    Set Variable    ${True}
        END
    END
    Should Be True    ${found}

TC-04 The list contains the expected number of comments
    [Tags]    AIT-3    jira:AIT-3    api    regression
    ${body}=    Get Comments Body
    Length Should Be    ${body}    ${EXPECTED_COMMENT_COUNT}

TC-05 A non-existent e-mail is not in the list
    [Tags]    AIT-3    jira:AIT-3    api    negative
    ${body}=    Get Comments Body
    FOR    ${item}    IN    @{body}
        ${email}=    Get From Dictionary    ${item}    email
        Should Not Be Equal    ${email}    ${NON_EXISTENT_EMAIL}
    END

TC-06 The e-mail comparison is case-sensitive
    [Tags]    AIT-3    jira:AIT-3    api    negative
    ${body}=    Get Comments Body
    FOR    ${item}    IN    @{body}
        ${email}=    Get From Dictionary    ${item}    email
        Should Not Be Equal    ${email}    ${WRONG_CASE_EMAIL}
    END

*** Keywords ***
Fetch Comments Once
    Create Session    jsonplaceholder    ${API_URL}    headers=${REQUEST_HEADERS}    timeout=30
    ${response}=    GET On Session    jsonplaceholder    /comments    expected_status=any
    Set Suite Variable    ${COMMENTS_RESPONSE}    ${response}

Get Comments Body
    ${body}=    Call Method    ${COMMENTS_RESPONSE}    json
    RETURN    ${body}
