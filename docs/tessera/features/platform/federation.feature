@platform @federation
Feature: Federate across stewards' nodes
  As an investigator working across programs
  I want one search, one count and one cohort request across nodes
  So that I can study data held by several stewards without anyone giving up custody

  Background:
    Given a federation hub with these nodes:
      | node          | steward                 | deployment          |
      | Heart         | National Heart Program  | on premises         |
      | Diabetes      | Coastal Diabetes Trust  | cloud provider one  |
      | Metro         | Metro Health Data Trust | cloud provider two  |
    And the hub holds no participant-level data

  @US-FED-01 @r3
  Scenario: Search across every node
    Given I am an anonymous visitor at the hub
    When I search for "cholesterol"
    Then I see matching variables from all three nodes, each labelled with its node and dataset

  @US-FED-01 @r3
  Scenario: Variable profiles are visible at the hub
    Given I am an anonymous visitor at the hub
    When I open a variable held at the "Heart" node
    Then I see its de-identified profile as the node published it
    And the hub holds no figure the node's floor would hide

  @US-FED-01 @r3
  Scenario: Harmonized concepts span nodes
    Given "Total cholesterol" is mapped to local variables at the "Heart" and "Diabetes" nodes
    When I open the harmonized concept "Total cholesterol"
    Then I see which nodes can answer criteria on it

  @US-FED-02 @r3
  Scenario: Counts are combined, each node applying its own policy
    Given the "Heart" node hides counts of 10 or fewer and the "Metro" node hides counts of 20 or fewer
    When I build an open cohort on harmonized concepts
    Then I see each node's count as that node chose to disclose it
    And I see an approximate total with a range that accounts for suppressed cells
    And the hub received no exact count from any node

  @US-FED-03 @r3
  Scenario: One request creates a snapshot at each node
    Given I am signed in and approved at the "Heart" and "Diabetes" nodes
    When I create a federated cohort on harmonized concepts
    Then I receive one federated identifier
    And each node where I am approved creates its own snapshot under its own rules
    And the federated manifest lists the per-node snapshots

  @US-FED-03 @r3
  Scenario: Retrieve a federated cohort with one call
    Given I have a federated identifier with snapshots at two nodes
    When I retrieve it with the SDK
    Then the SDK retrieves from each node directly and returns one table
    And each row is labelled with its node
    And no row-level data passed through the hub

  @US-FED-03 @US-LIVE-01 @r3
  Scenario: Each node applies its own live filter
    Given a participant at the "Heart" node withdraws consent
    When I retrieve the federated cohort again
    Then the "Heart" node withholds that participant's rows
    And the result reports the withheld rows by node

  @US-FED-04 @r3
  Scenario: A node decides for itself
    Given I am not approved at the "Metro" node
    When I create a federated cohort
    Then the "Metro" node declines
    And the federated manifest records that "Metro" contributed nothing and why

  @US-FED-04 @r3
  Scenario: A node can leave the federation
    When the "Diabetes" node leaves the federation
    Then its variables disappear from hub search
    And its existing snapshots remain retrievable directly from the node by its approved users

  @US-FED-04 @r3 @security
  Scenario: The hub cannot obtain rows from a node
    When the hub's own credentials are used to request row-level data from a node
    Then the node refuses

  @US-FED-05 @r3
  Scenario: Partial results are labelled when a node is unavailable
    Given the "Metro" node is not responding
    When I build an open cohort
    Then I see counts from "Heart" and "Diabetes"
    And I am told that "Metro" did not respond and the total is incomplete
