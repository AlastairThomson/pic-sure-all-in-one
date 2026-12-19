@open-tier @discovery
Feature: Build a cohort on the open tier without authorization
  As a prospective investigator
  I want to build and size a cohort before I have any approval
  So that I know my study is feasible and exactly which data to request

  Everything the open tier returns is an aggregate. No count of 10 or fewer is ever
  revealed, every count above that is perturbed, and no participant-level row ever
  leaves the protected plane. These rules are platform-wide and cannot be switched off.

  Background:
    Given the open-tier disclosure policy is:
      | rule                             | value                                                  |
      | floor                            | counts of 10 or fewer are shown as "≤10"               |
      | statistics                       | none over 10 or fewer participants                     |
      | interactive counts above floor   | perturbed by up to 3, never shown below 11             |
      | perturbation                     | fixed for a given set of participants                  |
    And I am an anonymous visitor on the open tier

  @US-DISC-05 @mvp
  Scenario: Build a cohort without signing in
    Given 1,482 participants in "HCS" truly match "Sex is Male and Race is Black or African American or White"
    When I add the criterion "Sex is Male"
    And I add the criterion "Race is Black or African American, or White"
    Then I see a count for "HCS" within 3 of 1,482, labelled as approximate
    And I was never asked to sign in

  @US-DISC-05 @mvp
  Scenario: The open builder supports groups, ranges and exclusions
    When I require all of:
      | criterion                              |
      | Sex is Male                            |
      | Hemoglobin A1c is at least 6.5         |
    And I require any of:
      | criterion                              |
      | Total cholesterol is at least 240      |
      | LDL cholesterol is at least 160        |
    And I exclude participants where "Smoking status" is "Current"
    Then I see an approximate count within 1 second
    And the count updates each time I change a criterion

  @US-DISC-07 @mvp
  Scenario Outline: Counts of 10 or fewer are never revealed
    Given <true count> participants in "HCS" truly match my cohort
    When I view the cohort count for "HCS"
    Then I see <shown>

    Examples:
      | true count | shown                    |
      | 0          | "≤10"                    |
      | 1          | "≤10"                    |
      | 7          | "≤10"                    |
      | 10         | "≤10"                    |
      | 11         | a number from 11 to 14   |
      | 12         | a number from 11 to 15   |

  @US-DISC-17 @mvp @security
  Scenario: Repeating a query cannot average the perturbation away
    Given I built a cohort and saw a count
    When I request the same count 100 more times
    Then I see the same count every time

  @US-DISC-17 @mvp @security
  Scenario: Rephrasing a query that selects the same people shows the same count
    Given I built "Sex is Male and Hemoglobin A1c is at least 6.5" and saw a count
    When I build "Hemoglobin A1c is at least 6.5 and Sex is Male"
    And I build the same cohort again with a redundant criterion that excludes nobody
    Then I see the same count each time

  @US-DISC-17 @mvp @security
  Scenario: Narrowing a cohort by a rare criterion does not reveal the rare count
    Given 1,482 participants truly match cohort A
    And 3 of them also match the rare criterion B
    When I view the counts for "A", "A and not B" and "A and B"
    Then the difference between the first two counts does not reliably equal 3
    And the count for "A and B" is "≤10"

  @US-DISC-06 @mvp
  Scenario: The cohort is broken down by dataset and consent group
    Given the true matches are:
      | dataset | consent group | participants |
      | HCS     | c1            | 4,210        |
      | HCS     | c2            | 1,975        |
      | HCS     | c3            | 830          |
      | CDR     | c1            | 2,640        |
      | CDR     | c2            | 6            |
    When I open the breakdown of my cohort
    Then each cell is within 3 of its true value, except that "CDR" "c2" shows "≤10"
    And any total shown is the sum of the figures shown, given as a range that does not reveal the "CDR" "c2" figure
    And each row names the consent group's use limitation and links to how to request it

  @US-DISC-13 @mvp
  Scenario: See category counts for a variable within my cohort
    Given I have built a cohort
    And within it "Smoking status" is truly Never 5,120, Former 2,410, Current 1,290 and Unknown 5
    When I open the distribution of "Smoking status" within the cohort
    Then "Never", "Former" and "Current" each show a count within 3 of the true value
    And "Unknown" shows "≤10"

  @US-DISC-13 @mvp
  Scenario: See range counts for a variable within my cohort
    Given I have built a cohort
    When I open the distribution of "Age at enrollment" within the cohort
    Then I see a count for each age band
    And any band holding 10 or fewer participants shows "≤10"
    And ages over 89 appear as a single band

  @US-DISC-14 @r2
  Scenario: See the mean and median of a variable within my cohort
    Given I have built a cohort in which 6,300 participants have a "Total cholesterol" value
    When I open the statistics for "Total cholesterol" within the cohort
    Then I see how many participants have a value, the mean and the median
    And I see no minimum, maximum or individual value

  @US-DISC-14 @r2
  Scenario: Statistics over too few participants are withheld
    Given I have built a cohort in which 9 participants have a "Lipoprotein(a)" value
    When I open the statistics for "Lipoprotein(a)" within the cohort
    Then the number with a value shows "≤10"
    And no mean or median is shown

  @US-DISC-16 @r2
  Scenario: Use a concept set with descendants in the open builder
    Given the dataset "MEN" holds EHR data in OMOP
    When I add the criterion "has a condition in the concept set Type 2 diabetes mellitus, including descendants"
    Then I see an approximate count of matching patients in "MEN"

  @US-DISC-16 @r2
  Scenario: Use a time window in the open builder
    Given the dataset "MEN" holds EHR data in OMOP
    When I require "Hemoglobin A1c above 7 % within 0 to 180 days after the first Type 2 diabetes diagnosis"
    Then I see that the count is in progress
    And I see an approximate count when it completes

  @US-DISC-15 @US-DISC-09 @mvp
  Scenario: Keep and share the cohort I built
    Given I have built a cohort
    When I copy the link to this cohort and a colleague opens it
    Then the colleague sees the same criteria
    And the link carries the definition only, never any result

  @US-DISC-15 @mvp
  Scenario: Reopen my open cohort in the authorized tier after approval
    Given I built a cohort on the open tier and kept its link
    And I have since been approved for "HCS" consent groups "c1" and "c2"
    When I sign in and open the cohort from its link
    Then the criteria are exactly as I built them
    And the count is now exact and limited to "HCS" "c1" and "c2"
    And I can go on to select variables and create a snapshot

  @US-DISC-08 @r2
  Scenario: Export a feasibility summary
    Given I have built a cohort and viewed its breakdown
    When I export the feasibility summary
    Then I receive a document with my criteria, the counts as shown to me, the datasets and consent groups matched, the data release and the date
    And the document states how the counts were protected

  @US-STW-09 @r2
  Scenario: A sensitive variable can be found but not used on the open tier
    Given the steward has marked "HIV status" as sensitive
    When I search the dictionary for "HIV status"
    Then I see the variable and that it requires authorized access
    And I cannot add it as a criterion on the open tier
    And it has no public profile

  @US-OPS-09 @r2 @security
  Scenario: Automated mining of counts is slowed and flagged
    When a client submits 500 near-identical cohort queries within one minute
    Then further queries from that client are refused for a period, with a clear message
    And the pattern is recorded for the security officer

  @US-OPS-09 @r2
  Scenario: Anonymous load does not slow approved users
    Given 2,000 anonymous visitors are building cohorts
    When an approved investigator runs an exact count
    Then the investigator's count meets its response-time target

  @US-DISC-05 @mvp @security
  Scenario: The open tier never returns participant-level data
    When I attempt to create a snapshot or retrieve rows without signing in
    Then I am told that row-level access requires sign-in and approval
    And no participant-level data is returned

  @US-DISC-17 @mvp @security
  Scenario: Open cohort counts are perturbed for every dataset, whatever its steward's settings
    Given every steward has applied their own disclosure settings
    When cohort counts above the floor are requested for each dataset
    Then no dataset returns its true count with certainty
    And no dataset's perturbation is narrower than the platform minimum

  @US-DISC-07 @mvp @security
  Scenario: No open-tier response of any kind contains a small count
    When every open-tier operation is exercised across the test datasets
    Then no response contains a count from 0 to 10 as a number
