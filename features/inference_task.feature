Feature: Inference Task
  As a Rails developer
  I want to create inference tasks for LLM operations
  So that I can generate text using AI models

  Scenario: Create inference task with default small model
    Given I create an inference task with prompt "What is AI?"
    Then the task should have a prompt
    And the task should use the small model
    And the task should have 4 stages

  Scenario: Create inference task with large model
    Given I create an inference task with prompt "Explain quantum computing" and model "large"
    Then the task should use the large model

  Scenario: Create inference task with custom model
    Given I create an inference task with prompt "Hello" and model "Xenova/gpt2"
    Then the task should use model "Xenova/gpt2"

  Scenario: Execute inference task
    Given I create an inference task with prompt "Test prompt"
    When I run the inference task
    Then all inference stages should be executed
    And the task should complete successfully
