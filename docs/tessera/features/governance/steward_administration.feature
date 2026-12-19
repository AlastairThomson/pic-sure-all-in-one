@governance @steward
Feature: Stewards declare and change the rules
  As a data steward
  I want to describe my dataset's access model and act on it directly
  So that the platform enforces my decisions and nobody else's

  Background:
    Given I am signed in as Dana, steward of the dataset "HCS"
    And the platform's disclosure minimums are a floor of 10 and a perturbation of up to 3

  @US-STW-01 @mvp
  Scenario: Declare a dataset's access model
    When I define these consent groups for "HCS":
      | consent group | use limitation                              |
      | c1            | General research use                        |
      | c2            | Health, medical and biomedical research     |
      | c3            | Disease-specific: cardiovascular            |
    And I set the request route and requirements for each
    Then each consent group is recorded in the source profile with its use condition
    And the open tier shows the use limitations and request routes I entered

  @US-STW-02 @mvp
  Scenario: Record a consent withdrawal in the console
    When I record that participant "HCS-000017" withdrew consent today
    Then the withdrawal is active within 60 seconds
    And I see confirmation of when it took effect

  @US-STW-02 @mvp
  Scenario: Record withdrawals through the API or a batch
    When my system submits a batch of 250 withdrawals for "HCS"
    Then all 250 are active within 60 seconds of acceptance
    And unknown participant identifiers are reported back without stopping the rest

  @US-STW-03 @mvp
  Scenario: Connect the system where my authority's decisions are made
    When I connect the access committee's decision feed for "HCS"
    Then each decision from that feed is held as verifiable evidence of a review decision
    And an authorization follows only after a binding evaluation of the remaining requirements
    And I see when the feed last updated and how stale it may be

  @US-STW-03 @mvp
  Scenario: Record a decision made outside the platform
    When I record the access committee's decision approving Dr. Rivera for "HCS" "c1" in the project "Lipids and Glycemia" until 31 December 2027
    Then the decision is held as a review decision under the committee's mandate, entered by me
    And after a binding evaluation Dr. Rivera holds an authorization for "HCS" "c1" in that project
    And the authorization ends by itself after 31 December 2027

  @US-STW-04 @mvp
  Scenario: Tighten the disclosure policy for my dataset
    When I raise the floor for "HCS" to 20
    Then open counts for "HCS" of 20 or fewer are shown as "≤20"
    And the profiles of "HCS" variables are republished under the new floor
    And the change applies to the next open query

  @US-STW-04 @mvp @security
  Scenario: The floor cannot be lowered below the platform's
    When I try to set the floor for "HCS" to 5
    Then the change is refused because the platform floor is 10

  @US-STW-04 @mvp @security
  Scenario: Perturbation of open cohort counts cannot be switched off
    When I try to turn off perturbation of interactive counts for "HCS"
    Then the change is refused because perturbation is mandatory on the open tier
    And open cohort counts for "HCS" are still perturbed

  @US-STW-04 @mvp @security
  Scenario: Perturbation cannot be narrowed below the platform minimum
    When I try to set the perturbation for "HCS" to less than 3
    Then the change is refused because the platform minimum is 3

  @US-STW-04 @r2
  Scenario: A steward can widen the perturbation
    When I set the perturbation for "HCS" to up to 5
    Then open cohort counts for "HCS" above the floor are perturbed by up to 5

  @US-STW-05 @r2
  Scenario: See who has used my dataset
    When I open the usage report for "HCS" for the last quarter
    Then I see each snapshot containing "HCS" data with its project, creator, consent groups and variables
    And I see each retrieval with who, when and how many rows
    And I see nothing about other stewards' datasets

  @US-STW-06 @r2
  Scenario: Suspend a consent group in an emergency
    When I suspend "HCS" "c2"
    Then within 60 seconds no count, cohort creation or retrieval returns "HCS" "c2" data to anyone
    And affected users are told that the consent group is suspended
    And lifting the suspension restores access without recreating snapshots

  @US-STW-07 @r2
  Scenario: Start a source profile from a template, then state the source's own rules
    Given I am also source policy steward of the real-world source "MEN"
    When I start the "MEN" profile from the "de-identified real-world data" template
    And I set its date-shift, age and geography obligations and its allowed environments
    Then snapshots of "MEN" data apply the obligations I stated
    And the governance card explains that access is by data use agreement
    And nothing is enforced merely because of the template's name

  @US-STW-08 @r3
  Scenario: Preview the impact of a change
    When I prepare to suspend "HCS" "c2"
    Then before I confirm I see how many users, projects and snapshots would be affected

  @US-STW-01 @mvp @security
  Scenario: A steward cannot change another steward's dataset
    When I attempt to record a withdrawal for a participant in "CDR"
    Then the action is refused
