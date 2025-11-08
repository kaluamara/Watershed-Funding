# Watershed Restoration Funding Smart Contract

## Overview

This smart contract facilitates transparent, milestone-based funding for watershed restoration projects on the Stacks blockchain. It enables community-driven project approval, structured fund disbursement, and impact tracking for environmental restoration initiatives.

## Features

- **Project Creation and Management**: Project owners can create restoration projects with defined funding goals and milestones
- **Milestone-Based Fund Release**: Funds are released incrementally as project milestones are completed and verified
- **Community Voting**: Contributors can vote on project approval with voting power based on contribution amount
- **Impact Tracking**: Submit and verify impact reports with measurable environmental metrics
- **Refund Mechanism**: Automatic refunds for cancelled projects
- **Multi-Contributor Support**: Track multiple funders per project with individual contribution records

## Project Lifecycle

1. **Creation**: Project owner creates a project with title, description, funding goal, and milestone count
2. **Funding**: Community members contribute STX tokens to the project
3. **Voting**: Community voting period to approve or reject the project
4. **Activation**: Contract owner activates approved projects
5. **Milestone Completion**: Funds are released as milestones are completed and verified
6. **Impact Reporting**: Project owners submit impact reports tracked by environmental metrics
7. **Completion or Cancellation**: Projects can be completed successfully or cancelled with refunds

## Project Status Constants

- `STATUS-PENDING (0)`: Project created, awaiting approval
- `STATUS-ACTIVE (1)`: Project approved and active
- `STATUS-COMPLETED (2)`: All milestones completed
- `STATUS-CANCELLED (3)`: Project cancelled, refunds available

## Core Functions

### Project Management

#### create-project
Creates a new watershed restoration project.

**Parameters:**
- `title` (string-ascii 100): Project title
- `description` (string-ascii 500): Project description
- `total-funding` (uint): Total funding required in microSTX
- `milestone-count` (uint): Number of milestones (1-20)

**Returns:** New project ID

**Requirements:**
- Non-empty title and description
- Positive funding amount
- Valid milestone count (1-20)

#### add-milestone
Adds a milestone to a project.

**Parameters:**
- `project-id` (uint): Project identifier
- `milestone-id` (uint): Milestone identifier (1 to milestone-count)
- `description` (string-ascii 200): Milestone description
- `funding-amount` (uint): Amount to release upon completion

**Requirements:**
- Must be project owner
- Valid milestone ID within project's milestone count
- Positive funding amount

#### activate-project
Activates a pending project (contract owner only).

**Parameters:**
- `project-id` (uint): Project identifier

**Requirements:**
- Must be contract owner
- Project status must be PENDING

#### complete-milestone
Completes a milestone and releases associated funds.

**Parameters:**
- `project-id` (uint): Project identifier
- `milestone-id` (uint): Milestone identifier

**Requirements:**
- Must be contract owner
- Project must be active
- Milestone not already completed

#### complete-project
Marks a project as completed (contract owner only).

**Parameters:**
- `project-id` (uint): Project identifier

**Requirements:**
- Must be contract owner
- Project must be active

#### cancel-project
Cancels a project, enabling refunds (contract owner only).

**Parameters:**
- `project-id` (uint): Project identifier

**Requirements:**
- Must be contract owner
- Project cannot already be completed

### Funding

#### fund-project
Contribute STX tokens to a project.

**Parameters:**
- `project-id` (uint): Project identifier
- `amount` (uint): Amount to contribute in microSTX

**Requirements:**
- Project must be pending or active
- Positive contribution amount

#### request-refund
Request refund for a cancelled project.

**Parameters:**
- `project-id` (uint): Project identifier

**Requirements:**
- Project must be cancelled
- Caller must have contributed to the project

### Community Voting

#### initiate-community-voting
Starts the voting period for a project (contract owner only).

**Parameters:**
- `project-id` (uint): Project identifier

**Constants:**
- `VOTING-PERIOD`: 1440 blocks (approximately 10 days)

**Requirements:**
- Must be contract owner
- Project must be pending

#### vote-on-project
Cast a vote on a project during the voting period.

**Parameters:**
- `project-id` (uint): Project identifier
- `vote` (uint): VOTE-APPROVE (1) or VOTE-REJECT (2)

**Voting Power Calculation:**
- Contribution <= 1,000,000 microSTX: 1 vote
- Contribution <= 5,000,000 microSTX: 2 votes
- Contribution <= 10,000,000 microSTX: 3 votes
- Contribution > 10,000,000 microSTX: 5 votes

**Requirements:**
- Must have contributed to the project
- Voting period must be active
- Cannot vote twice

#### finalize-voting
Finalizes voting and updates project status (contract owner only).

**Parameters:**
- `project-id` (uint): Project identifier

**Outcome:**
- If approve votes > reject votes: Project becomes ACTIVE
- Otherwise: Project becomes CANCELLED

**Requirements:**
- Must be contract owner
- Voting period must have ended
- Voting must still be active (not already finalized)

### Impact Reporting

#### submit-impact-report
Submit an impact report with environmental metrics.

**Parameters:**
- `project-id` (uint): Project identifier
- `metrics` (string-ascii 300): Impact metrics description
- `water-quality-improvement` (uint): Water quality improvement score
- `habitat-restoration-area` (uint): Restored habitat area measurement

**Returns:** New report ID

**Requirements:**
- Must be project owner
- Project must be active or completed
- Valid metric ranges (0-100,000,000)

#### verify-impact-report
Verify an impact report and update project impact score (contract owner only).

**Parameters:**
- `project-id` (uint): Project identifier
- `report-id` (uint): Report identifier
- `impact-score-increase` (uint): Amount to increase project's impact score (0-10,000)

**Requirements:**
- Must be contract owner
- Report must exist and not be already verified

## Read-Only Functions

- `get-project`: Retrieve project details
- `get-milestone`: Retrieve milestone details
- `get-funder-contribution`: Get a funder's contribution amount
- `get-project-counter`: Get total number of projects created
- `get-voting-stats`: Get voting statistics for a project
- `get-user-vote`: Get a user's vote on a project
- `get-impact-report`: Retrieve an impact report
- `get-voting-result`: Get the outcome of voting (approved/rejected with vote counts)

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS (100)`: Caller lacks required permissions
- `ERR-PROJECT-NOT-FOUND (101)`: Project does not exist
- `ERR-PROJECT-ALREADY-EXISTS (102)`: Project ID already in use
- `ERR-INSUFFICIENT-FUNDS (103)`: Insufficient funds for operation
- `ERR-INVALID-AMOUNT (104)`: Invalid funding amount
- `ERR-MILESTONE-NOT-FOUND (105)`: Milestone does not exist
- `ERR-MILESTONE-ALREADY-COMPLETED (106)`: Milestone already completed
- `ERR-PROJECT-NOT-ACTIVE (107)`: Project is not in active status
- `ERR-INVALID-STATUS (108)`: Invalid status for requested operation
- `ERR-INVALID-MILESTONE-COUNT (109)`: Milestone count out of valid range
- `ERR-TRANSFER-FAILED (110)`: Token transfer failed
- `ERR-ALREADY-VOTED (111)`: User has already voted
- `ERR-VOTING-CLOSED (112)`: Voting period has ended
- `ERR-VOTING-STILL-OPEN (113)`: Voting period still active
- `ERR-REFUND-NOT-AVAILABLE (114)`: Refund not available for this project
- `ERR-NO-CONTRIBUTION (115)`: No contribution found for caller
- `ERR-INVALID-VOTE (116)`: Invalid vote value
- `ERR-INVALID-INPUT (117)`: Invalid input parameter

## Data Structures

### Project
- `project-owner`: Project creator's principal
- `title`: Project name
- `description`: Project details
- `total-funding`: Total funding goal
- `released-funding`: Amount released so far
- `status`: Current project status
- `milestone-count`: Number of milestones
- `created-at`: Block height at creation
- `impact-score`: Cumulative impact score
- `total-contributors`: Number of unique contributors

### Milestone
- `description`: Milestone description
- `funding-amount`: Funds to release upon completion
- `completed`: Completion status
- `completed-at`: Block height when completed
- `verified-by`: Principal who verified completion

### Impact Report
- `reporter`: Report submitter's principal
- `metrics`: Impact metrics description
- `water-quality-improvement`: Water quality metric
- `habitat-restoration-area`: Habitat restoration metric
- `reported-at`: Block height when reported
- `verified`: Verification status

## Usage Example

```clarity
;; 1. Create a project
(contract-call? .watershed-restoration create-project
    "River Delta Cleanup"
    "Restore native vegetation and improve water quality in the delta region"
    u50000000
    u3)

;; 2. Add milestones
(contract-call? .watershed-restoration add-milestone
    u1
    u1
    "Phase 1: Site assessment and planning"
    u10000000)

;; 3. Fund the project
(contract-call? .watershed-restoration fund-project u1 u5000000)

;; 4. Initiate voting
(contract-call? .watershed-restoration initiate-community-voting u1)

;; 5. Vote on the project
(contract-call? .watershed-restoration vote-on-project u1 u1)

;; 6. Finalize voting (after voting period)
(contract-call? .watershed-restoration finalize-voting u1)

;; 7. Complete milestone (after work done)
(contract-call? .watershed-restoration complete-milestone u1 u1)

;; 8. Submit impact report
(contract-call? .watershed-restoration submit-impact-report
    u1
    "Water quality improved by 30%, native plants established"
    u30
    u5000)

;; 9. Verify impact report
(contract-call? .watershed-restoration verify-impact-report u1 u1 u50)
```

## Security Considerations

- Only the contract owner can activate projects, complete milestones, verify reports, and finalize voting
- Only project owners can add milestones and submit impact reports
- Funds are held in the contract and released only upon milestone completion
- Contributors can only vote once per project
- Refunds are only available for cancelled projects
- All state-changing operations include comprehensive validation checks