@ingest
Feature: Load data and publish versioned releases
  As a data engineer
  I want to load datasets in their native form and publish them atomically
  So that users always see a complete, validated, versioned release

  Background:
    Given I am signed in as Morgan, a data engineer

  @US-ING-01 @mvp
  Scenario: Load a study delivered as tables with a data dictionary
    Given a delivery for "HCS" containing subject, consent and phenotype tables with a data dictionary
    When I stage the delivery
    Then every variable in the dictionary becomes a concept with its type, unit and description
    And every subject is assigned to the consent group stated in the consent table

  @US-ING-01 @mvp
  Scenario: Load an EHR extract in OMOP
    Given a delivery for "MEN" containing OMOP CDM 5.4 tables and vocabulary
    When I stage the delivery
    Then standard concepts and their hierarchy are searchable in the dictionary
    And clinical events, including laboratory results, are available to cohort criteria

  @US-ING-01 @r3
  Scenario: Load imaging-study records
    Given a delivery for "MEN" containing imaging-study records that reference image files
    When I stage the delivery
    Then imaging studies are available to cohort criteria
    And each record keeps a link to its images without the images being copied

  @US-ING-01 @mvp
  Scenario: EHR data in another form is not accepted
    Given a delivery for "MEN" that is not in OMOP CDM
    When I stage the delivery
    Then it is rejected with a message that EHR data must be delivered in OMOP

  @US-ING-08 @mvp
  Scenario: Variable profiles are computed when a release is published
    Given a validated release is staged
    When I publish it
    Then every variable in every dataset of the release has a profile computed from that release
    And profile pages on the open tier show the new release

  @US-ING-08 @mvp @security
  Scenario: Profiles are checked against the disclosure floor before publication
    Given a validated release is staged
    When its profiles are computed
    Then no published figure is a count of 10 or fewer
    And no hidden figure can be calculated from the figures published with it
    And the release is not published if either check fails

  @US-ING-02 @mvp
  Scenario: A validation report precedes publication
    Given I staged a delivery in which 12 subjects have no consent group and one variable's values contradict its declared type
    When I validate the staged release
    Then the report lists both problems with the affected counts and examples of identifiers
    And the release cannot be published until they are resolved or explicitly waived by the steward

  @US-ING-03 @mvp
  Scenario: Publishing is atomic
    Given a validated release "2027.1" is staged while "2026.4" is current
    When I publish "2027.1"
    Then every query started after publication uses "2027.1"
    And no query ever sees a mixture of the two releases

  @US-ING-03 @mvp
  Scenario: Roll back a release
    Given "2027.1" was published and a serious problem is found
    When I roll back to "2026.4"
    Then new counts and cohorts use "2026.4" again
    And snapshots already pinned to "2026.4" were never affected

  @US-ING-05 @mvp
  Scenario: Participants keep their identity across releases
    Given participant "HCS-000017" exists in release "2026.4"
    When release "2027.1" is published containing the same participant with additional data
    Then a withdrawal recorded for "HCS-000017" before "2027.1" still applies in "2027.1"
    And snapshots pinned to "2026.4" still identify the same participant

  @US-ING-05 @mvp
  Scenario: An identifier is never reused for a different participant
    Given participant "HCS-000099" was removed from the source
    When a later release adds new participants
    Then none of them receives the internal identity that "HCS-000099" had

  @US-ING-04 @r2
  Scenario: Add a dataset without rebuilding the others
    Given the current release contains "HCS" and "CDR"
    When I stage a release that adds "MEN" and leaves the others unchanged
    Then only "MEN" is processed
    And the published release contains all three datasets

  @US-ING-06 @r2
  Scenario: Map variables to a harmonized concept
    Given "HCS" has the variable "Total cholesterol" and "CDR" has the variable "Cholesterol, total"
    When a curator maps both to the harmonized concept "Total cholesterol"
    Then a criterion on the harmonized concept matches participants from both datasets
    And a snapshot can return both under one column

  @US-ING-06 @r2
  Scenario: Dictionary curation does not require reloading data
    When a curator corrects a variable's description and adds a synonym
    Then search reflects the change without a new data release

  @US-ING-07 @US-LIVE-09 @r2
  Scenario: Retract a release
    Given release "2027.1" is published and snapshots are pinned to it
    When the steward retracts "2027.1"
    Then counts and new cohorts no longer use "2027.1"
    And every snapshot pinned to "2027.1" is blocked
    And the owners of those snapshots are notified
