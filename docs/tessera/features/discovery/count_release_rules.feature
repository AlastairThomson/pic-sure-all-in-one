@open-tier @discovery
Feature: Each source's own rule governs every count it contributes
  As a source policy steward and a study participant
  I want counts released source by source, under each source's rule
  So that my data is protected the same way wherever it appears

  The platform's floor of 10 and its perturbation are minimums. A source's
  count-release rule can only be stricter.

  Background:
    Given the platform disclosure policy hides counts of 10 or fewer and perturbs interactive counts
    And the source "HCS" adds no stricter rule
    And the source "MEN" hides counts of 20 or fewer
    And I am an anonymous visitor on the open tier

  @US-DISC-19 @mvp
  Scenario: One cohort, each source under its own rule
    Given my cohort truly matches 15 participants in "HCS" and 15 patients in "MEN"
    When I view the cohort counts
    Then "HCS" shows a number from 12 to 18
    And "MEN" shows "≤20"

  @US-DISC-19 @mvp
  Scenario: Counts are given per source
    Given my cohort matches participants in "HCS" and "CDR"
    When I view the cohort counts
    Then I see one figure for "HCS" and one for "CDR"
    And any total shown is the sum of those figures, labelled as participant records, not distinct people

  @US-DISC-19 @mvp
  Scenario: A total hides what its parts hide
    Given my cohort truly matches 4,210 participants in "HCS" and 6 in "CDR"
    When I view the cohort counts
    Then "CDR" shows "≤10"
    And the total is shown as a range that does not reveal the "CDR" figure

  @US-DISC-19 @mvp @security
  Scenario: A count that needs matching people across sources is not offered
    When I try to require a variable from "HCS" and a variable from "CDR" of the same person
    Then I am told that this needs the two sources' records to be linked
    And I am told that linkage must be authorized by both sources
    And no such count is given

  @US-DISC-19 @mvp
  Scenario: A source that links its own data offers it as one source
    Given "HCS" publishes a distribution in which it has already linked its survey to its clinical records
    When I build a cohort using both kinds of variable from that distribution
    Then I see a count for "HCS"

  @US-DISC-20 @r2
  Scenario: A source may require sign-in for counts
    Given the "MEN" profile requires a signed-in identity for feasibility counts
    When I build a cohort that includes "MEN" without signing in
    Then I see the dictionary and variable profiles of "MEN"
    And in place of a count for "MEN" I am told that this source gives counts to signed-in users
    And counts for sources that allow anonymous counts are still shown

  @US-DISC-20 @r2
  Scenario: Signing in is enough; approval is not needed
    Given the "MEN" profile requires a signed-in identity for feasibility counts
    And I sign in with an identity proofed to the level "MEN" requires
    And I hold no authorization for "MEN"
    When I build a cohort that includes "MEN"
    Then I see a count for "MEN" under its count-release rule

  @US-DISC-21 @r2 @security
  Scenario: A count that would isolate a small group against an earlier answer is withheld
    Given I received a count for cohort A in "HCS", which truly matches 1,482 participants
    When I ask for the count of "A and not B", which truly matches 1,479
    Then the count is withheld because it is too close to an earlier answer
    And I am told why

  @US-DISC-21 @r2 @security
  Scenario: Padding both queries with the same unrelated group does not help
    Given I received a count for "A or C" in "HCS"
    When I ask for the count of "(A and not B) or C", which differs from it by 3 participants
    Then the count is withheld

  @US-DISC-21 @r2 @security
  Scenario: Anonymous callers are compared together
    Given one anonymous visitor received a count for cohort A in "HCS"
    When a different anonymous visitor asks for the count of "A and not B", which differs by 3 participants
    Then the count is withheld

  @US-DISC-21 @r2
  Scenario: Ordinary refinement is not affected
    Given I received a count for cohort A in "HCS", which truly matches 1,482 participants
    When I ask for the count of "A and Smoking status is Never", which truly matches 640
    Then I see a count

  @US-DISC-21 @US-OPS-04 @r2
  Scenario: Every feasibility query is logged
    When I request a cohort count
    Then a feasibility query is recorded with its criteria, the sources it touched, the time and the figures released
    And the record holds no participant-level data
