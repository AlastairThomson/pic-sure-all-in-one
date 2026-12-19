@access @open-tier
Feature: State the project first and see what is available for it
  As a prospective investigator
  I want to say what my project is for before I search
  So that every result tells me honestly whether my project could use it

  A signal is the presentation of an advisory policy decision. It is never derived
  from a source's tier label.

  Background:
    Given these sources, pathways and consent groups:
      | source | name                       | tier label | consent group | use condition                                        |
      | HCS    | Heartland Cohort Study     | Controlled | c1            | General research use                                 |
      | HCS    | Heartland Cohort Study     | Controlled | c2            | Health, medical and biomedical research              |
      | HCS    | Heartland Cohort Study     | Controlled | c3            | Disease-specific: cardiovascular                     |
      | CDR    | Coastal Diabetes Registry  | Registered | c1            | General research use                                 |
      | CDR    | Coastal Diabetes Registry  | Registered | c2            | Health research, not-for-profit use only             |
      | CVR    | Cardiac Device Registry    | Controlled | c1            | Disease-specific: cardiovascular                     |
      | SLP    | HCS Sleep Substudy         | Controlled | c1            | General research use; requires access to HCS first   |
      | NBI    | Neighborhood Index         | Public     | none          | Public release                                       |
    And I am an anonymous visitor on the open tier

  @US-REQ-06 @mvp
  Scenario: State a project without signing in
    When I state a project with the purpose "health research", the disease focus "dementia" and no commercial intent
    Then my project is shown above the search
    And I was not asked to sign in

  @US-REQ-06 @mvp
  Scenario: Without a project, results carry no signal
    Given I have not stated a project
    When I search the dictionary for "sleep"
    Then the results show no availability signal
    And I am invited to state my project to see what it could use

  @US-REQ-07 @mvp
  Scenario Outline: Every result carries an availability signal for my project
    Given I have stated a non-commercial health research project on dementia
    When I search and see a result from "<source>"
    Then its signal is "<signal>"
    And the signal says "<detail>"

    Examples:
      | source | signal                        | detail                                          |
      | NBI    | Available now                 | public release                                  |
      | HCS    | Needs review                  | by the HCS access committee                     |
      | SLP    | Available after prerequisites | access to HCS                                   |
      | CVR    | Not compatible                | cardiovascular research only                    |

  @US-REQ-07 @US-PDP-02 @mvp
  Scenario: A signal explains itself
    Given I have stated a non-commercial health research project on dementia
    When I open the signal on "HCS"
    Then I see each requirement that is not yet met and who satisfies it
    And I see which consent groups are compatible with my project and which are not, with the reason

  @US-REQ-07 @mvp
  Scenario: Changing the project changes the signals
    Given I have stated a non-commercial health research project on dementia
    And "CVR" shows "Not compatible"
    When I change the disease focus to "cardiovascular disease"
    Then "CVR" shows "Needs review"

  @US-PDP-03 @US-REQ-07 @mvp
  Scenario: A governance card shows compatibility group by group
    Given I have stated a non-commercial health research project on dementia
    When I open the governance card for "HCS"
    Then consent groups "c1" and "c2" are shown as compatible with my project
    And consent group "c3" is shown as not compatible, because it is limited to cardiovascular research

  @US-PDP-04 @US-REQ-06 @mvp
  Scenario: Undetermined commercial intent is not guessed
    Given I have stated a health research project on dementia and left commercial intent undetermined
    When I open the governance card for "CDR"
    Then consent group "c2" is shown as undetermined, not as compatible
    And I am told that stating my commercial intent would settle it

  @US-PDP-05 @mvp
  Scenario: The same tier label can mean different outcomes
    Given I have stated a non-commercial health research project on dementia
    When I see results from "HCS" and "CVR", which both carry the tier label "Controlled"
    Then "HCS" shows "Needs review" and "CVR" shows "Not compatible"

  @US-PDP-05 @mvp
  Scenario: A tier label is shown as the source writes it and decides nothing
    When the steward of "CDR" renames its tier label from "Registered" to "Tier 2" and changes nothing else
    Then the label shown for "CDR" is "Tier 2"
    And no signal or decision for "CDR" changes

  @US-DISC-18 @mvp
  Scenario: See how many matching participants my project could actually use
    Given I have stated a non-commercial health research project on dementia
    And my cohort truly matches these participants in "HCS":
      | consent group | participants |
      | c1            | 4,210        |
      | c2            | 1,975        |
      | c3            | 830          |
    When I view the cohort count for "HCS"
    Then I see about 7,015 matching participants
    And I see that about 6,185 of them are in consent groups compatible with my project

  @US-REQ-04 @US-REQ-07 @authorized-tier @mvp
  Scenario: A source I already hold a grant for is available now
    Given I am signed in as Dr. Rivera, who holds a current authorization for "HCS" consent groups "c1" and "c2"
    When I search and see a result from "HCS"
    Then its signal is "Available now"

  @US-REQ-07 @US-AUTH-10 @authorized-tier @mvp
  Scenario: A renewable lapse is shown as a prerequisite, not as a refusal
    Given I am signed in as Jo, whose authorization for "HCS" is suspended because Jo's training has expired
    When I search and see a result from "HCS"
    Then its signal is "Available after prerequisites"
    And the signal says that renewing my training restores access
