@rwd
Feature: Laboratory results and imaging alongside EHR records
  As an approved investigator
  I want labs and imaging studies together with clinical history
  So that I can study them as one record without handling image files I may not hold

  Background:
    Given the dataset "MEN" holds EHR data in OMOP, including laboratory results and imaging-study records
    And image files remain in the steward's image store

  @US-RWD-11 @open-tier @r3
  Scenario: Size a cohort by imaging on the open tier
    Given I am an anonymous visitor on the open tier
    When I add the criterion "has an imaging study with modality MRI of the brain"
    Then I see an approximate count of matching patients

  @US-RWD-11 @authorized-tier @r3
  Scenario: Combine laboratory and imaging criteria
    Given I am signed in as Dr. Rivera, approved for the "MEN" de-identified tier
    When I require "Hemoglobin A1c above 7 %" and "an MRI of the brain within 365 days after that result"
    Then I see an exact count of matching patients

  @US-RWD-11 @authorized-tier @r3
  Scenario: Imaging studies are returned as records with links
    Given Dr. Rivera created a snapshot that includes imaging studies
    When Dr. Rivera retrieves the snapshot as FHIR
    Then each imaging study is an ImagingStudy resource referencing its Patient
    And each carries a link to its images, not the images themselves

  @US-RWD-11 @US-GET-07 @authorized-tier @r3 @security
  Scenario: An image link is checked when it is followed
    Given Dr. Rivera retrieved an ImagingStudy while approved
    When Dr. Rivera's approval ends and Dr. Rivera follows the image link
    Then access to the images is refused

  @US-RWD-11 @authorized-tier @r3 @security
  Scenario: Only images registered as de-identified are linked from a de-identified tier
    Given an imaging study whose images the steward has not registered as de-identified
    When Dr. Rivera creates a snapshot under the de-identified tier
    Then that study's record carries no image link

  @US-RWD-11 @US-RWD-06 @authorized-tier @r3
  Scenario: A patient's opt-out covers their images
    Given a patient with imaging studies has opted out
    When anyone follows a previously issued link to that patient's images
    Then access to the images is refused
