@authorized-tier @rwd
Feature: Cohorts over real-world data in OMOP
  As an approved investigator
  I want to define cohorts with standard concepts and time windows
  So that I can study EHR data the way OMOP tooling expects

  Background:
    Given the dataset "MEN" holds EHR data in OMOP CDM 5.4
    And I am signed in as Dr. Rivera, approved for the "MEN" de-identified tier

  @US-RWD-01 @r2
  Scenario: A concept set includes descendants
    Given "Type 2 diabetes mellitus" has more specific descendant concepts in the vocabulary
    When I add the criterion "has a condition in the concept set Type 2 diabetes mellitus, including descendants"
    Then the cohort includes patients recorded with any descendant concept
    And the count equals that of listing every descendant explicitly

  @US-RWD-01 @r2
  Scenario: A concept set can exclude a branch
    When I define a concept set that includes "Diabetes mellitus" with descendants and excludes "Gestational diabetes" with descendants
    Then no patient is included solely because of a gestational diabetes record

  @US-RWD-02 @US-BLD-11 @r2
  Scenario: A time window relative to an index event
    Given the index event is each patient's first "Type 2 diabetes mellitus" diagnosis
    When I require "Hemoglobin A1c above 7 % within 0 to 180 days after the index event"
    Then a patient with an A1c of 8.1 % 90 days after their first diagnosis is included
    And a patient whose only A1c above 7 % was 400 days after their first diagnosis is not included
    And a patient whose only A1c above 7 % was before their first diagnosis is not included

  @US-RWD-02 @r2
  Scenario: Require prior observation before the index event
    When I require at least 365 days of observation before the index event
    Then patients first seen less than 365 days before their index event are not included

  @US-BLD-11 @r2
  Scenario: Temporal counts show progress when they take longer
    When I run a count with a temporal criterion that takes more than 2 seconds
    Then I see that the count is in progress
    And I receive the exact count when it completes

  @US-RWD-03 @r2
  Scenario: Results arrive as an OMOP CDM subset
    Given I selected the concept sets "Type 2 diabetes mellitus" and "Hemoglobin A1c"
    When I create the cohort with the OMOP relational output
    Then the snapshot contains "person", "condition_occurrence" and "measurement" tables in CDM 5.4 structure
    And "condition_occurrence" and "measurement" contain only cohort members and only the selected concept sets
    And the vocabulary rows needed to interpret the included concepts are provided
    And the relational model declares the CDM keys

  @US-RWD-03 @r2
  Scenario: Existing OMOP tooling can read the result
    Given I have an OMOP relational snapshot
    When I load its tables into a database using the declared model
    Then standard CDM queries over "person", "condition_occurrence" and "measurement" run unchanged

  @US-RWD-10 @r3
  Scenario: Import an ATLAS cohort definition
    Given I have a cohort definition exported from OHDSI ATLAS
    When I import it
    Then its concept sets, index event and inclusion rules appear as an editable cohort definition

  @US-RWD-10 @r3
  Scenario: Unsupported parts of an imported definition are reported, not dropped
    Given I have an ATLAS definition that uses a construct the platform does not support
    When I import it
    Then I am told exactly which construct is unsupported
    And the cohort cannot be created until I resolve it
