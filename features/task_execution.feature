Feature: Task Execution
  As a Rails developer
  I want to execute AI tasks with multiple stages
  So that I can process data through a pipeline

  Scenario: Execute a simple task with all stages
    Given I have a task
    And I add a stage named "stage1"
    And I add a stage named "stage2"
    And I add a stage named "stage3"
    When I run the task
    Then the task should complete successfully
    And all stages should be executed
    And the task status should be "completed"

  Scenario: Task stops on stage failure
    Given I have a task
    And I add a stage named "stage1"
    And I add a failing stage named "stage2"
    And I add a stage named "stage3"
    When I run the task
    Then the task should fail
    And stage "stage1" should be executed
    And stage "stage2" should be executed
    And stage "stage3" should not be executed
    And the task status should be "failed"

  Scenario: Task merges stage results into context
    Given I have a task
    And I add a stage that returns "key1" with value "value1"
    And I add a stage that returns "key2" with value "value2"
    When I run the task
    Then the task context should include "key1" with value "value1"
    And the task context should include "key2" with value "value2"
