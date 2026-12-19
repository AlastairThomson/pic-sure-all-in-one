@access @governance
Feature: From an authority's decision to a grant for named people
  As a native authority and as an investigator
  I want the decision recorded as it was made and the grant to match it exactly
  So that access is what was decided, for whom it was decided, and nothing more

  The authority decides. The platform grants, and only after a binding evaluation
  permits it.

  Background:
    Given Dr. Rivera submitted an access request for "HCS" consent groups "c1" and "c2"
    And the request names Dr. Rivera, Sam and Jo, all of Lakeview University
    And the request asks for 24 months in the "Secure Research Workspace"
    And the request was routed to the "HCS access committee"

  @US-REQ-14 @r2
  Scenario: The authority receives a complete request, sorted by what it needs from them
    When a member of the HCS access committee opens the request
    Then it is presented by governance dimension
    And for each dimension it separates what was checked automatically and verified, what evidence the committee should confirm, and what needs the committee's judgment
    And each automatically verified item shows its evidence and how it was verified

  @US-REQ-14 @US-PDP-01 @r2
  Scenario: The authority sees the evaluation a grant would rely on
    When a member of the HCS access committee opens the request
    Then they see the result of a binding evaluation of the request as submitted
    And it is the same result the pre-check showed the researcher

  @US-REQ-15 @r2
  Scenario: The authority asks for clarification
    When the HCS access committee asks whether the requested geographic precision is needed
    Then Dr. Rivera's tracker shows "Clarification requested" with the question
    And the committee's review clock is paused
    And when Dr. Rivera answers, the request returns to review and the clock resumes

  @US-REQ-15 @r2
  Scenario: The authority approves with conditions and a narrower scope
    When the HCS access committee approves for 12 months instead of 24, for named users only, with a progress report due at month 11
    Then the decision is recorded as approved with conditions, under the committee's mandate
    And the decision records each condition and the evidence the committee considered
    And the decision is not itself a grant

  @US-REQ-15 @r2
  Scenario: The authority declines with reasons
    When the HCS access committee declines the request and gives its reasons
    Then Dr. Rivera sees the decision and the reasons
    And no authorization is recorded

  @US-AUTH-09 @mvp @security
  Scenario: A decision alone gives no access
    Given the HCS access committee has approved with conditions
    And Dr. Rivera has not yet accepted the conditions
    When Dr. Rivera requests an exact count over "HCS"
    Then the request is refused because no authorization exists yet
    And Dr. Rivera is shown the steps that remain

  @US-REQ-12 @r2
  Scenario: The decision is shown condition by condition
    Given the HCS access committee has approved with conditions
    When Dr. Rivera opens the decision
    Then each condition is stated in plain language with what it changes in the request
    And the steps left before access are listed: accept the conditions, sign the data use certification, and have each named user confirm current training

  @US-REQ-12 @r2
  Scenario: Accepting the conditions records the duties done before access
    Given the HCS access committee has approved with conditions
    When Dr. Rivera accepts the conditions and each named user attests
    Then each pre-access duty is recorded as fulfilled, with who fulfilled it and when

  @US-AUTH-09 @mvp
  Scenario: The grant is issued after a binding evaluation and says exactly what it covers
    Given the conditions are accepted and the pre-access duties are fulfilled
    When the platform evaluates the final use context in binding mode and the result is Permit
    Then an authorization is recorded that names Dr. Rivera, Sam and Jo
    And it covers "HCS" consent groups "c1" and "c2" of the current data release
    And it lists the permitted actions and the "Secure Research Workspace" as the only environment
    And it is valid for 12 months
    And it records the evaluation, the decision and the mandate it rests on

  @US-AUTH-10 @mvp
  Scenario: One person's lapsed training holds back only that person
    Given the conditions are accepted
    And Jo's data-security training has expired
    When the authorization is recorded
    Then Dr. Rivera and Sam have active access
    And Jo's access is shown as waiting for training renewal
    And when Jo renews the training Jo's access becomes active without a new request

  @US-AUTH-09 @mvp @security
  Scenario: A project member who is not named receives nothing
    Given an authorization names Dr. Rivera, Sam and Jo
    And Alex has been added to the project but is not named in the authorization
    When Alex retrieves a snapshot created under that authorization
    Then Alex receives no rows

  @US-REQ-13 @r2
  Scenario: Adding a person is an amendment
    Given an authorization names Dr. Rivera, Sam and Jo
    When Dr. Rivera asks to add a postdoctoral researcher from another university
    Then Dr. Rivera is told that adding a person needs an amendment
    And an amendment to the "HCS" request is prepared, already filled in
    And the new person has no access until the authority decides the amendment

  @US-AUTH-11 @r2
  Scenario: The principal investigator can narrow a team member's access
    Given an authorization names Dr. Rivera, Sam and Jo
    When Dr. Rivera limits Jo to consent group "c1" for six months
    Then Jo can retrieve only "c1" rows, and only for those six months

  @US-AUTH-11 @r2 @security
  Scenario: Narrowing a grant can never widen it
    Given an authorization names Dr. Rivera, Sam and Jo for 12 months
    When Dr. Rivera tries to give Jo access for 18 months, or to give access to someone not named
    Then both changes are refused

  @US-REQ-13 @r2
  Scenario: A grant pinned to one data release does not extend to the next
    Given Dr. Rivera's authorization covers data release "2026.4"
    When data release "2027.1" is published and Dr. Rivera asks to re-materialize a cohort on it
    Then the request is refused because the authorization does not cover "2027.1"
    And an amendment for the new release is offered

  @US-REQ-13 @r2
  Scenario: Changing the environment is an amendment
    Given Dr. Rivera's authorization lists only the "Secure Research Workspace"
    When Dr. Rivera asks to work in a different environment that "HCS" also allows
    Then an amendment is prepared
    And access from the new environment is refused until the amendment is decided
