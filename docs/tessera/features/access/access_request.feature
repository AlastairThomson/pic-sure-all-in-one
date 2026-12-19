@access
Feature: Build, pre-check and route an access request
  As an investigator
  I want one request that the platform pre-fills, checks and sends to each authority
  So that I enter each fact once and learn what is required before I submit

  The platform routes requests to the competent authority and enforces the result.
  It never decides on a source's behalf.

  Background:
    Given the source "HCS" is governed by the "HCS access committee" and requires:
      | requirement                                                        | satisfied by                       |
      | identity proofed to the required assurance level                   | the researcher                     |
      | current human-subjects and data-security training                  | each named user                    |
      | an institutional agreement, co-signed for this request             | the institutional signing official |
      | a local ethics determination of approval or exemption              | the researcher's ethics board      |
      | a decision by the HCS access committee                             | the HCS access committee           |
    And the source "CDR" is governed by the "Coastal Registry access office"
    And "HCS" allows processing only in the "Secure Research Workspace"

  @US-REQ-01 @open-tier @mvp
  Scenario: A governance card says what access involves
    Given I am an anonymous visitor on the open tier
    When I open the governance card for "HCS"
    Then I see the competent authority and how long review usually takes
    And I see every prerequisite and who satisfies it
    And I see the environments in which the data may be processed
    And I see the consent groups with their use conditions
    And I see the acknowledgment text publications must carry

  @US-REQ-01 @open-tier @mvp
  Scenario: A review-duration estimate is not a validity period
    Given I am an anonymous visitor on the open tier
    When I open the governance card for "HCS"
    Then the review duration is labelled as an estimate of how long a decision takes
    And the period for which access is normally granted is shown separately

  @US-REQ-01 @US-STW-11 @open-tier @mvp
  Scenario: A card shows which profile version it came from and what is verified
    Given I am an anonymous visitor on the open tier
    When I open the governance card for "HCS"
    Then I see the version of the source profile the card was generated from
    And any statement not yet confirmed by the source's steward is labelled as unverified

  @US-REQ-02 @authorized-tier @r2
  Scenario: The request is organized by dimension and mostly filled in already
    Given I am signed in as Dr. Rivera with a stated project and a cohort built on the open tier
    When I start an access request for "HCS"
    Then the request is organized by governance dimension
    And my purpose, disease focus and commercial intent are filled in from my project
    And my identity assurance, training and institution are filled in from my identity record
    And the authority, legal instruments and allowed environments are filled in from the source's profile
    And the feasibility query I ran and the profile version I read are attached

  @US-REQ-02 @authorized-tier @r2
  Scenario: I add only what the platform cannot know
    Given I have started an access request for "HCS"
    When I name my team, choose an environment, describe my methods and outputs, and upload my ethics determination
    Then the request is complete for submission

  @US-REQ-08 @authorized-tier @r2
  Scenario: The pre-check names each unmet requirement and who satisfies it
    Given I have started an access request for "HCS" and not yet uploaded an ethics determination
    When I look at the pre-check
    Then it lists "a local ethics determination of approval or exemption" as unmet, to be satisfied by my ethics board
    And it lists the co-signature as pending with the institutional signing official
    And it does not say only that documents are missing

  @US-REQ-08 @authorized-tier @r2
  Scenario: The pre-check updates as the request is completed
    Given the pre-check lists the ethics determination as unmet
    When I upload an exemption determination that names me and this data arrangement
    Then the pre-check no longer lists it
    And the pre-check reads "Needs review by the HCS access committee"

  @US-REQ-08 @US-PDP-03 @authorized-tier @r2
  Scenario: An incompatible consent group is left out automatically, with the reason
    Given my project is non-commercial health research on dementia
    When I start an access request for "HCS"
    Then consent groups "c1" and "c2" are included
    And consent group "c3" is excluded because it is limited to cardiovascular research
    And the request is not refused because of "c3"

  @US-REQ-09 @authorized-tier @r2
  Scenario: The signing official co-signs
    Given my request for "HCS" is complete
    When my institution's signing official confirms that the request falls within our standing agreement and co-signs
    Then the institutional agreement requirement is met
    And the request can be submitted

  @US-REQ-09 @authorized-tier @r2
  Scenario: The signing official declines
    Given my request for "HCS" is complete
    When my institution's signing official declines to co-sign and gives a reason
    Then the tracker shows the reason
    And the request is not sent to any authority

  @US-REQ-09 @US-PDP-04 @authorized-tier @r2 @security
  Scenario: A co-signature satisfies the institutional requirement and nothing else
    Given my request has a co-signature but no ethics determination and no access-committee decision
    When the request is evaluated
    Then the ethics requirement and the access-committee requirement are both still unmet

  @US-REQ-03 @authorized-tier @r2
  Scenario: One request goes to each native authority
    Given my project needs "HCS" and "CDR"
    When I submit
    Then one access request is sent to the "HCS access committee"
    And a separate access request is sent to the "Coastal Registry access office"
    And each records the identifier its authority's system gave it

  @US-REQ-10 @authorized-tier @r2
  Scenario: Each request has its own state and clock
    Given I submitted requests for "HCS" and "CDR"
    When "CDR" is approved while "HCS" is still in review
    Then the tracker shows "CDR" as approved and "HCS" as in review, each with its own elapsed time
    And nothing shows my project as a whole as granted

  @US-REQ-11 @authorized-tier @r2
  Scenario: A request that depends on another pathway is held, then sent
    Given the "HCS Sleep Substudy" can be requested only once access to "HCS" is held
    And I submitted requests for both
    When the request for "HCS" is still in review
    Then the substudy request is shown as held for a prerequisite
    And when my authorization for "HCS" becomes valid the substudy request is sent without my doing anything

  @US-REQ-04 @authorized-tier @mvp
  Scenario: See my access status for each source after signing in
    Given I am signed in as Dr. Rivera, who holds a current authorization for "HCS" consent groups "c1" and "c2"
    When I open the source list
    Then "HCS" "c1" and "c2" are shown as available to me, with the date the authorization ends
    And "HCS" "c3" is shown as not compatible with my project, with the reason

  @US-REQ-05 @authorized-tier @r2
  Scenario: Be told when access becomes active
    Given my request for "CDR" has been approved and I have completed the steps before access
    When my authorization for "CDR" is recorded
    Then I am notified that access is active
    And "CDR" shows "Available now"
