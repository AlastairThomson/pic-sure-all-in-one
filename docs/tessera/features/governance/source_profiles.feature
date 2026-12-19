@governance @steward
Feature: A source's rules live in its own versioned profile
  As a source policy steward
  I want one authoritative, versioned description of my source's governance
  So that discovery, requests and decisions all follow my rules and can show where they came from

  Background:
    Given I am signed in as Dana, source policy steward of "HCS"

  @US-STW-01 @mvp
  Scenario: Author a source profile
    When I describe the consent groups of "HCS" with their use conditions, its pathway and tier label, the competent authority, the prerequisites, the allowed environments and the count-release rule
    And I confirm the profile
    Then the governance card for "HCS" shows what I entered
    And availability signals for "HCS" follow from it

  @US-STW-01 @mvp
  Scenario: Discovery, requests and decisions read the same profile
    Given I published version 4.2 of the "HCS" profile
    When a governance card is shown, a request is routed and a decision is evaluated for "HCS"
    Then each cites version 4.2

  @US-STW-01 @mvp
  Scenario: A profile is versioned, never overwritten
    Given version 4.2 of the "HCS" profile is published
    When I publish a change
    Then the profile becomes version 4.3
    And version 4.2 remains available to anyone reproducing an earlier decision

  @US-STW-11 @mvp
  Scenario: An imported statement is shown as unverified
    Given a statement about "HCS" was imported from a spreadsheet and I have not confirmed it
    When a visitor opens the governance card for "HCS"
    Then the statement is shown, labelled as unverified

  @US-STW-11 @US-PDP-04 @mvp @security
  Scenario: An unverified statement cannot decide anything
    Given the only statement that "HCS" permits a particular environment is unverified
    When a use context naming that environment is evaluated in binding mode
    Then the decision is not Permit

  @US-STW-11 @mvp
  Scenario: Confirming a statement lets it bind
    Given the only statement that "HCS" permits a particular environment is unverified
    When I confirm the statement
    Then a use context naming that environment can be permitted

  @US-STW-12 @mvp
  Scenario Outline: A withdrawal does what the consent group's terms say
    Given consent group "<group>" of "HCS" declares that a withdrawal takes effect "<effect>"
    And a participant in that group is in an existing snapshot
    When I record that the participant has withdrawn
    Then <outcome>

    Examples:
      | group | effect                   | outcome                                                                                 |
      | c1    | at once                  | the participant is excluded from every count and retrieval within 60 seconds            |
      | c2    | at the next data release | the participant remains in existing snapshots and is absent from the next data release  |

  @US-STW-12 @mvp
  Scenario: Immediate is the default
    Given a consent group whose profile declares no withdrawal effect
    When I record that a participant in it has withdrawn
    Then the participant is excluded from every count and retrieval within 60 seconds

  @US-STW-12 @US-LIVE-06 @r2
  Scenario: Holders are told what a withdrawal means for them
    Given a participant in an existing snapshot has withdrawn
    When the withdrawal's effect is applied
    Then each holder of an affected snapshot is told what changed and what their obligations require of them
    And nothing claims that copies already released have been deleted

  @US-STW-13 @r2
  Scenario: A community-governed variable stays out of open aggregates
    Given the "HCS" profile marks "Tribal affiliation" as governed by the community's own authority
    When a visitor on the open tier searches for it
    Then they see that the variable exists and who governs it
    And it has no public profile
    And it cannot be used as a criterion or a breakdown on the open tier

  @US-STW-13 @r2 @security
  Scenario: Row-level use of a community-governed variable needs the community's decision
    Given the "HCS" profile marks "Tribal affiliation" as governed by the community's own authority
    When a use context that includes the variable has an access-committee approval and an ethics determination but no decision from the community's authority
    Then the decision is Indeterminate, pending that authority
    And no authorization is recorded
