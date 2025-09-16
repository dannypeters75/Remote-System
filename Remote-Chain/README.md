# Decentral Work Protocol - Blockchain-based Remote Team Management System Contract

A blockchain-based remote team management system built on the Stacks blockchain that enables decentralized project coordination, task assignment, performance tracking, reputation management, and automated cryptocurrency payments for distributed teams.

## Overview

DecentralWork Protocol is a smart contract solution designed to facilitate remote work coordination through blockchain technology. It provides a trustless environment where project owners can create projects, assign tasks to team members, track progress, and automatically distribute payments upon task completion.

## Features

- **Project Management**: Create and manage projects with budget allocation
- **Team Management**: Add team members to projects (up to 20 members per project)
- **Task Assignment**: Assign tasks to team members with deadlines and payment amounts
- **Status Tracking**: Real-time task status updates
- **Automated Payments**: Automatic STX token transfers upon task completion
- **Reputation System**: Worker rating and performance tracking
- **Access Control**: Role-based permissions for project owners and team members

## System Constants

- Maximum team members per project: 20
- Rating scale: 1-5
- Project status: "active"
- Task statuses: "pending", "completed"

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS (u100)`: User lacks permission for the operation
- `ERR-PROJECT-NOT-FOUND (u101)`: Project does not exist
- `ERR-TASK-NOT-FOUND (u102)`: Task does not exist
- `ERR-INVALID-STATUS-CHANGE (u103)`: Invalid task status transition
- `ERR-INSUFFICIENT-PROJECT-FUNDS (u104)`: Not enough funds for operation
- `ERR-PROJECT-ALREADY-EXISTS (u105)`: Project ID already in use
- `ERR-TASK-ALREADY-EXISTS (u106)`: Task ID already in use
- `ERR-INVALID-PARAMETERS (u107)`: Invalid input parameters
- `ERR-MEMBER-ALREADY-EXISTS (u108)`: Team member already added
- `ERR-PROJECT-TEAM-FULL (u109)`: Maximum team size reached

## Data Structures

### Project Registry
- Project ID (unique identifier)
- Project owner (principal)
- Project name (max 50 characters)
- Project details (max 500 characters)
- Total budget (uint)
- Current status (max 20 characters)
- Creation block height
- Team members list

### Task Registry
- Parent project ID
- Task ID (unique within project)
- Assigned worker (principal)
- Task name (max 50 characters)
- Task description (max 500 characters)
- Deadline block height
- Payment amount
- Task status
- Creation block height

### Worker Profiles
- Worker address (principal)
- Completed tasks count
- Total earned amount
- Average rating
- Rating count

## Public Functions

### Project Management

#### `create-project`
Creates a new project with the specified parameters.

**Parameters:**
- `name` (string-ascii 50): Project name
- `description` (string-ascii 500): Project description
- `budget` (uint): Total project budget

**Returns:** Project ID on success

#### `add-team-member`
Adds a new member to an existing project team.

**Parameters:**
- `project-id` (uint): Target project ID
- `new-member` (principal): Address of the new team member

**Access:** Project owner only

### Task Management

#### `assign-task`
Creates and assigns a new task to a team member.

**Parameters:**
- `project-id` (uint): Parent project ID
- `name` (string-ascii 50): Task name
- `description` (string-ascii 500): Task description
- `worker` (principal): Assigned worker address
- `deadline` (uint): Deadline block height
- `payment` (uint): Payment amount in STX

**Access:** Project owner only

#### `update-task-status`
Updates the status of an existing task.

**Parameters:**
- `project-id` (uint): Parent project ID
- `task-id` (uint): Task ID
- `new-status` (string-ascii 20): New status

**Access:** Project owner or assigned worker

#### `complete-task-and-pay`
Marks a task as completed and transfers payment to the worker.

**Parameters:**
- `project-id` (uint): Parent project ID
- `task-id` (uint): Task ID

**Access:** Assigned worker only

### Reputation Management

#### `rate-worker`
Submits a rating for a worker, updating their reputation score.

**Parameters:**
- `worker` (principal): Worker address
- `rating` (uint): Rating value (1-5)

## Read-Only Functions

### `get-project-info`
Retrieves complete project information.

**Parameters:**
- `project-id` (uint): Project ID

**Returns:** Project data structure or none

### `get-task-info`
Retrieves complete task information.

**Parameters:**
- `project-id` (uint): Parent project ID
- `task-id` (uint): Task ID

**Returns:** Task data structure or none

### `get-worker-stats`
Retrieves worker performance statistics.

**Parameters:**
- `worker` (principal): Worker address

**Returns:** Worker profile data or none

### `check-project-access`
Verifies if a user has access to a project.

**Parameters:**
- `project-id` (uint): Project ID
- `user` (principal): User address

**Returns:** Boolean access status

### `check-project-ownership`
Verifies if a user owns a specific project.

**Parameters:**
- `project-id` (uint): Project ID
- `user` (principal): User address

**Returns:** Boolean ownership status

## Usage Workflow

1. **Project Creation**: Project owner creates a project using `create-project`
2. **Team Assembly**: Project owner adds team members using `add-team-member`
3. **Task Assignment**: Project owner assigns tasks to team members using `assign-task`
4. **Task Execution**: Workers update task status and complete tasks
5. **Payment Processing**: Workers call `complete-task-and-pay` to receive payment
6. **Reputation Building**: Team members rate workers using `rate-worker`

## Security Features

- Role-based access control for all operations
- Input validation for all parameters
- Automatic payment processing with built-in safeguards
- Immutable task and project records
- Reputation system to build trust

## Deployment Requirements

- Stacks blockchain network
- STX tokens for gas fees and payments
- Compatible Stacks wallet for interaction