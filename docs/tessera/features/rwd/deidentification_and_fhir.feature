@authorized-tier @rwd
Feature: Real-world data follows its own rules
  As a data steward of EHR data
  I want release rules that differ from consented research data
  So that de-identification, opt-outs and delivery limits are applied by the platform

  Background:
    Given the dataset "MEN" uses the "de-identified real-world data" governance profile
    And Dr. Rivera is approved for the "MEN" de-identified tier under a data use agreement

  @US-RWD-05 @r2
  Scenario: Dates are shifted consistently for each person
    Given a patient has a diagnosis on one date and a lab result 90 days later
    When Dr. Rivera creates and retrieves a snapshot containing both
    Then neither date equals its true date
    And the lab result is still exactly 90 days after the diagnosis

  @US-RWD-05 @r2
  Scenario: Date shifts are consistent within a project
    Given Dr. Rivera creates two snapshots in the same project containing the same patient
    When both are retrieved
    Then the patient's dates are shifted by the same amount in both

  @US-RWD-05 @r2
  Scenario Outline: Identifying detail is generalized
    Given a patient whose <attribute> is <true value>
    When Dr. Rivera retrieves a snapshot containing that patient
    Then the released <attribute> is <released value>

    Examples:
      | attribute    | true value | released value |
      | age in years | 93         | 90 or older    |
      | ZIP code     | 60614      | 606            |

  @US-RWD-05 @r2
  Scenario: The manifest records which obligations were applied
    When Dr. Rivera opens the snapshot's manifest
    Then it states that date shifting, age grouping and geographic generalization were applied
    And it does not disclose the shift

  @US-RWD-05 @r2
  Scenario: A different tier releases different detail
    Given Sam is approved for the "MEN" limited tier, which releases true dates
    When Sam creates and retrieves a snapshot
    Then the dates in Sam's snapshot are the true dates

  @US-RWD-06 @r2
  Scenario: An opt-out is honored
    Given a patient in "MEN" has opted out of research use
    When Dr. Rivera runs a count, creates a cohort or retrieves an earlier snapshot
    Then the patient is not counted and none of their rows are returned

  @US-RWD-06 @r2
  Scenario: A protected category needs its own approval
    Given substance-use treatment records in "MEN" are a protected category
    And Dr. Rivera has no specific approval for that category
    When Dr. Rivera searches, counts and creates a cohort
    Then those records do not contribute to counts
    And they are absent from the snapshot

  @US-RWD-09 @r2
  Scenario: Small cells are suppressed even for authorized users
    Given the "MEN" profile suppresses aggregate cells below 11
    When Dr. Rivera views a distribution where a category holds 4 patients
    Then that category is shown as "< 11"

  @US-RWD-09 @r2
  Scenario: A row-level request that risks re-identification is stopped
    Given the "MEN" profile requires every combination of requested quasi-identifiers to cover at least 11 patients
    When Dr. Rivera requests a snapshot whose quasi-identifiers would single out groups smaller than 11
    Then creation is refused with an explanation
    And Dr. Rivera is offered more general forms of those variables

  @US-RWD-07 @r3
  Scenario: An enclave-only tier is retrievable from the enclave
    Given the "MEN" limited tier is enclave-only
    And Sam is approved for that tier
    When Sam retrieves a snapshot from an approved secure workspace
    Then the rows are returned

  @US-RWD-07 @r3 @security
  Scenario: An enclave-only tier is not retrievable from outside the enclave
    Given the "MEN" limited tier is enclave-only
    And Sam is approved for that tier
    When Sam retrieves the same snapshot from a laptop outside the enclave
    Then the retrieval is refused because the environment is not approved
    And no rows are returned

  @US-RWD-04 @r3
  Scenario: Results arrive as FHIR bulk data
    Given "MEN" is also available as FHIR R4
    When Dr. Rivera creates a cohort with FHIR output and starts a bulk export of it
    Then Dr. Rivera receives newline-delimited Patient, Condition and Observation resources for cohort members only
    And every resource reference resolves within the export

  @US-RWD-04 @r3
  Scenario: FHIR data can be delivered as flattened views
    When Dr. Rivera selects a flattened view of Observation for the cohort
    Then the snapshot contains a table with one row per observation and declared columns

  @US-RWD-08 @r3
  Scenario: A data refresh leaves existing snapshots frozen
    Given Dr. Rivera has a snapshot of "MEN" pinned to the March refresh
    When the June refresh is published
    Then the snapshot still returns the March data
    And Dr. Rivera can re-materialize the cohort on the June refresh

  @US-RWD-08 @r3
  Scenario: A record removed at the source is withheld from earlier snapshots
    Given a patient record in an earlier snapshot was deleted at the source in the June refresh
    When Dr. Rivera retrieves the earlier snapshot
    Then that patient's rows are withheld

  @US-RWD-08 @r3
  Scenario: Merged patient records keep one identity
    Given two patient records in the March refresh are merged into one in the June refresh
    When Dr. Rivera re-materializes the cohort on the June refresh
    Then the merged patient appears once
