@rwd @authorized-tier
Feature: Derived data from an authorized linkage operator
  As an investigator
  I want enrichment such as an area-level index joined by the source's own broker
  So that I can use it without ever receiving the identifiers behind it

  The platform does not link records. It accepts derived data from the operator a
  source authorizes, and delivers it only under the grant that allowed the linkage.

  Background:
    Given the "HCS" profile allows geographic enrichment only through the "HCS linkage service"
    And Dr. Rivera's authorization permits a neighborhood index decile, with no geography finer than state

  @US-RWD-12 @r3
  Scenario: The operator's derived column appears in the snapshot
    Given the HCS linkage service has supplied a neighborhood index decile for the participants in scope
    When Dr. Rivera creates a snapshot that selects the decile
    Then the snapshot has a decile column for each participant
    And it contains no address, no block group and no geographic identifier finer than state

  @US-RWD-12 @r3 @security
  Scenario: Derived data is delivered only under the grant that allowed it
    Given Sam holds an authorization for "HCS" that does not include the linkage
    When Sam creates a snapshot and selects the decile
    Then the decile is not available to Sam

  @US-RWD-12 @r3 @security
  Scenario: The platform will not perform a linkage itself
    When Dr. Rivera asks to join participants to an external file by address
    Then the request is refused
    And Dr. Rivera is told that linkage needs a plan carried out by the source's authorized operator

  @US-RWD-12 @r3
  Scenario: A new linkage is a change that needs a decision
    Given Dr. Rivera's authorization permits only the neighborhood index decile
    When Dr. Rivera asks for an additional linked variable
    Then an amendment is prepared for the authority
    And the additional variable is unavailable until the amendment is decided
