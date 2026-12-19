@open-tier @discovery
Feature: De-identified variable profiles for every dataset
  As a prospective investigator
  I want summary statistics for every variable without an account
  So that I can judge whether a dataset can answer my question before I request it

  A profile is a fixed table published with each data release. It is exact above the
  floor and reveals nothing at or below it.

  Background:
    Given the disclosure floor hides every count of 10 or fewer as "≤10"
    And I am an anonymous visitor on the open tier

  @US-DISC-12 @mvp
  Scenario: A numeric variable's profile
    When I open the profile of "Total cholesterol" in the dataset "HCS"
    Then I see how many participants have a value and how many do not
    And I see the mean and the median, with the unit "mg/dL"
    And I see counts of participants by range
    And I see no minimum, no maximum and no individual value

  @US-DISC-12 @mvp
  Scenario: A categorical variable's profile
    Given "Race" in "HCS" truly has White 6,020, Black or African American 3,950, Asian 410 and Pacific Islander 4
    When I open the profile of "Race" in "HCS"
    Then I see White 6,020, Black or African American 3,950 and Asian 410
    And "Pacific Islander" shows "≤10"
    And the total with a value is shown as a range, so the hidden count cannot be calculated

  @US-DISC-12 @mvp
  Scenario: Counts by range, as for age
    When I open the profile of "Age at enrollment" in "HCS"
    Then I see a count of participants in each age band
    And any band holding 10 or fewer participants shows "≤10"
    And ages over 89 appear as a single band

  @US-DISC-12 @mvp
  Scenario: Statistics over too few participants are withheld
    Given only 9 participants in "CDR" have a "Lipoprotein(a)" value
    When I open the profile of "Lipoprotein(a)" in "CDR"
    Then the number with a value shows "≤10"
    And no mean, median or range counts are shown

  @US-DISC-17 @mvp @security
  Scenario: A hidden category cannot be recovered by subtraction
    Given "Insurance type" in "CDR" truly has Private 600, Public 395 and Uninsured 5, for 1,000 participants in total
    When I open the profile of "Insurance type" in "CDR"
    Then "Uninsured" shows "≤10"
    And the figures shown do not allow the "Uninsured" count to be calculated

  @US-DISC-12 @mvp
  Scenario: Profiles above the floor are exact and the same for everyone
    Given "Sex" in "HCS" truly has Female 5,412 and Male 4,972
    When two different visitors open the profile of "Sex" in "HCS"
    Then both see Female 5,412 and Male 4,972

  @US-DISC-12 @mvp
  Scenario: Compare one variable across datasets
    Given "Total cholesterol" is harmonized across "HCS" and "CDR"
    When I open the harmonized variable "Total cholesterol"
    Then I see each dataset's profile side by side

  @US-DISC-12 @r2
  Scenario: EHR concepts have profiles too
    Given the dataset "MEN" holds EHR data in OMOP
    When I open the profile of the laboratory concept "Hemoglobin A1c" in "MEN"
    Then I see how many patients have a result, the mean and median, and counts by range

  @US-DISC-12 @mvp
  Scenario: A profile states the data release it describes
    When I open any variable's profile
    Then I see which data release it was computed from and when

  @US-STW-10 @r2
  Scenario: A dataset can be discoverable through profiles alone
    Given the steward of "Northern Registry" has supplied profiles but hosts no rows on the platform
    When I open a variable of "Northern Registry"
    Then I see its profile, labelled as supplied by the steward
    And I see that the dataset cannot be used in cohort counts here
    And I see how to request access from its steward

  @US-STW-10 @r2 @security
  Scenario: Supplied profiles that break the floor are rejected
    Given a steward submits profiles in which a category count is 6
    When the profiles are validated
    Then they are rejected, naming the figures that break the floor
    And nothing from the submission is published
