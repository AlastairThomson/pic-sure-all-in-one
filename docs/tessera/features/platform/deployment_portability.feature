@platform @portability
Feature: The same behavior on every deployment
  As a platform operator
  I want to deploy on premises or on any supported cloud
  So that the choice of infrastructure never changes what users experience

  @US-OPS-01 @mvp
  Scenario: Deploy on a single host with open-source components only
    Given a single Linux host with a container runtime
    When I start the single-host profile
    Then the open tier, the authorized tier and the API are reachable
    And every component in use is open source
    And the MVP behavior suite passes against it

  @US-OPS-01 @r2
  Scenario: Deploy on Kubernetes with open-source components only
    Given a Kubernetes cluster
    When I install the chart with the open-source profile
    Then each role runs as its own scalable workload
    And the behavior suite passes against it

  @US-OPS-02 @r3
  Scenario Outline: The behavior suite passes on every profile
    Given a deployment using the "<profile>" profile
    When the complete behavior suite is run against it
    Then every scenario passes

    Examples:
      | profile       |
      | open-source   |
      | aws           |
      | azure         |
      | google-cloud  |

  @US-OPS-02 @r3
  Scenario Outline: Each shim satisfies each port's contract
    Given the "<profile>" shim
    When the conformance suite for every port is run against it
    Then every conformance test passes

    Examples:
      | profile       |
      | open-source   |
      | aws           |
      | azure         |
      | google-cloud  |

  @US-OPS-02 @r3
  Scenario: Responses do not depend on the profile
    Given the same data release loaded into two deployments on different profiles
    When the same sequence of API requests is sent to both
    Then the responses are identical apart from host names, identifiers and timestamps

  @US-OPS-02 @r3
  Scenario: Core code is free of provider dependencies
    When the build checks dependencies
    Then no core crate depends on a cloud provider's SDK

  @US-OPS-03 @r2
  Scenario: Operators can see whether targets are met
    Given the platform is running under load
    When I open the operations dashboards
    Then I see request rates, error rates and latency percentiles for search, counts, creation and retrieval
    And I see how fresh the governance state is on every node
    And a request can be followed across services by its trace identifier

  @US-OPS-03 @r2
  Scenario: Alerts fire on service-level breaches
    When count latency exceeds its target for the alerting window
    Then an alert is raised to the operator

  @US-OPS-05 @r2
  Scenario: Restore from backup within the recovery objectives
    Given backups are taken on the configured schedule
    When the metadata store is lost and restored from backup
    Then at most 15 minutes of metadata changes are lost
    And service is restored within 4 hours
    And no revocation recorded before the backup point is lost

  @US-OPS-05 @r2 @security
  Scenario: After a restore, access is denied until governance state is current
    Given the metadata store was restored from a backup older than the latest governance changes
    When the platform starts
    Then row-level access is refused until evidence and decision sources have been re-read

  @US-OPS-08 @r2
  Scenario: Upgrade without downtime
    Given users are running counts and retrievals
    When the platform is upgraded to a new version
    Then no request fails because of the upgrade

  @US-OPS-08 @r2
  Scenario: Switch data release without downtime
    Given users are running counts
    When a new data release is published
    Then no request fails because of the switch
    And each request is answered entirely from one release
