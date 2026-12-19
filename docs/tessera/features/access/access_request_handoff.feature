@access
Feature: Hand off to the data steward to request access
  As a prospective investigator
  I want to know exactly what to request and from whom
  So that the steward's own process can approve me

  The platform never decides access. It explains the route and recognizes the outcome.

  Background:
    Given dataset "HCS" is stewarded by "National Heart Program" through a data access committee
    And dataset "MEN" is stewarded by "Metro Health Data Trust" under a data use agreement

  @US-REQ-01 @open-tier @mvp
  Scenario: A dataset states how access is requested
    Given I am an anonymous visitor on the open tier
    When I open the access information for "HCS"
    Then I see the steward, the request route and the accession for each consent group
    And I see what the steward requires, such as institutional sign-off or ethics approval

  @US-REQ-01 @open-tier @mvp
  Scenario: Different governance regimes show different routes
    Given I am an anonymous visitor on the open tier
    When I open the access information for "MEN"
    Then I see that access is by data use agreement and required training
    And I see the available access tiers and what each tier releases

  @US-REQ-02 @open-tier @r2
  Scenario: Build a request packet from a feasibility query
    Given I am an anonymous visitor on the open tier
    And my feasibility query matched consent groups in "HCS" and "CDR"
    When I generate a request packet
    Then it lists each matched dataset and consent group with its accession and use limitation
    And it includes my feasibility summary
    And it groups the items by steward

  @US-REQ-03 @open-tier @r2
  Scenario: Hand off to a steward's request system
    Given I have a request packet with items stewarded by "National Heart Program"
    When I choose to continue with that steward
    Then I am taken to the steward's request system with the accessions carried over
    And the platform records only that a hand-off occurred, not any decision

  @US-REQ-04 @authorized-tier @mvp
  Scenario: See my access status per dataset after signing in
    Given I am signed in as an investigator approved for "HCS" consent groups "c1" and "c2"
    When I open the dataset list
    Then "HCS" "c1" and "c2" are shown as approved, with their expiry dates
    And "HCS" "c3" is shown as not approved, with a link to request it

  @US-REQ-05 @authorized-tier @r2
  Scenario: Be told when new access becomes active
    Given I am an investigator who has asked to be notified about "CDR" "c1"
    When the steward's system reports my approval for "CDR" "c1"
    Then I receive a notification that the access is active
    And "CDR" "c1" appears as approved the next time I open the dataset list
