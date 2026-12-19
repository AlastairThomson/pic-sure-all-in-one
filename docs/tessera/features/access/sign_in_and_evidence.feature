@authorized-tier @access
Feature: Sign in, hold evidence once, and have decisions recognized
  As an investigator
  I want my existing identity, credentials and approvals to work
  So that I am asked for each thing once and nothing outlives what it rests on

  Background:
    Given the platform trusts the identity broker "Research Identity Broker"
    And decisions of the "HCS" access committee are published as passport visas

  @US-AUTH-01 @mvp
  Scenario: Sign in with an institutional identity
    Given I have an account at my institution but none on the platform
    When I sign in through the identity broker
    Then I am signed in to the authorized tier
    And I was not asked to create a platform password

  @US-AUTH-02 @US-AUTH-09 @mvp
  Scenario: A decision made elsewhere is recognized as evidence, then evaluated
    Given my passport carries a controlled-access visa for "HCS" consent group "c1"
    And every other requirement of "HCS" is met
    When I sign in
    Then the visa is verified for issuer, signature, scope and validity
    And after a binding evaluation an authorization naming me is recorded for "HCS" "c1"
    And I hold no authorization for "HCS" "c2"
    And nobody approved anything inside the platform

  @US-AUTH-02 @mvp @security
  Scenario: A visa does not by itself give access
    Given my passport carries a controlled-access visa for "HCS" consent group "c1"
    And my data-security training has expired
    When I sign in
    Then no authorization is recorded for "HCS" "c1"
    And I am told that renewing my training is what remains

  @US-AUTH-08 @mvp
  Scenario: My credentials are held once and their expiry is shown
    Given the platform holds my identity proofing, my training certificates and my institution's standing agreement
    When I open my credentials
    Then I see each item with who issued it and when it expires
    And I am warned about any item that expires within 30 days
    And I am not asked for any of them again when I start a request

  @US-AUTH-08 @mvp
  Scenario: Identity assurance is recorded and never grants anything
    Given my identity has been proofed to the level a source requires
    When I sign in
    Then my assurance level is recorded
    And I hold no authorization because of it

  @US-AUTH-03 @mvp
  Scenario: Review my authorizations
    Given I am signed in and hold authorizations for "HCS" "c1" and "CDR" "c1"
    When I open my authorizations
    Then I see each with its source and consent groups, the project, the permitted actions, the environments, the date it ends and what it rests on

  @US-AUTH-04 @mvp
  Scenario: Work within an approved project
    Given my approval for "HCS" "c1" is tied to the project "Lipids and Glycemia"
    And I am also a member of the project "Sleep Study", which has no approval for "HCS"
    When I switch to the project "Sleep Study"
    Then counts and cohorts in that project exclude "HCS"

  @US-AUTH-05 @mvp
  Scenario: Create a personal access token for a script
    Given I am signed in
    When I create a read-only token that expires in 30 days
    Then I am shown the token once
    And the token appears in my token list with its scope and expiry

  @US-AUTH-05 @mvp @security
  Scenario: A revoked token stops working at once
    Given I created a personal access token
    When I revoke it
    Then a request using that token is refused as unauthenticated

  @US-AUTH-05 @mvp @security
  Scenario: A token identifies me but carries no approvals
    Given I created a personal access token while approved for "HCS" "c1"
    When my approval for "HCS" "c1" ends
    Then a request using the token receives no "HCS" "c1" rows

  @US-AUTH-06 @r2 @security
  Scenario: Idle sessions end and sensitive actions need recent authentication
    Given I have been idle on the authorized tier longer than the configured limit
    When I try to create a cohort
    Then I am asked to authenticate again before the action proceeds

  @US-AUTH-07 @mvp @security
  Scenario: Access is denied when governance state cannot be verified
    Given the platform has been unable to refresh its ledger and overlay for longer than the allowed staleness
    When I request an exact count
    Then the request is refused with a message that access cannot be verified right now
    And no data is returned
    And I am told when to try again
