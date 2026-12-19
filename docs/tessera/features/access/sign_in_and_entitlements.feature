@authorized-tier @access
Feature: Sign in and have approvals recognized
  As an approved investigator
  I want my existing identity and approvals to work
  So that nothing is granted twice and nothing outlives its approval

  Background:
    Given the platform trusts the identity broker "Research Identity Broker"
    And the steward of "HCS" publishes approvals as passport visas

  @US-AUTH-01 @mvp
  Scenario: Sign in with an institutional identity
    Given I have an account at my institution but none on the platform
    When I sign in through the identity broker
    Then I am signed in to the authorized tier
    And I was not asked to create a platform password

  @US-AUTH-02 @mvp
  Scenario: Approvals are recognized from the steward's visas
    Given my passport carries a controlled-access visa for "HCS" consent group "c1"
    When I sign in
    Then I am entitled to "HCS" "c1"
    And I am not entitled to "HCS" "c2"
    And nobody approved anything inside the platform

  @US-AUTH-03 @mvp
  Scenario: Review my entitlements
    Given I am signed in with approvals for "HCS" "c1" and "CDR" "c1"
    When I open my entitlements
    Then I see each access unit with its source, the project it applies to and its expiry date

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
  Scenario: Access is denied when entitlements cannot be verified
    Given the platform has been unable to confirm entitlements for longer than the allowed staleness
    When I request an exact count
    Then the request is refused with a message that access cannot be verified right now
    And no data is returned
    And I am told when to try again
