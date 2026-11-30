# Milestone 4, Part 2 – Review of the Home Service Booking Platform

Reviewer: Léa-Maude Montpetit

## Reviewed project

- Repository: https://dev.azure.com/2468641/Home%20Service%20Booking%20Platform/_git/HomeServiceBookingPlatform
- Branch: feature/milestone-4-security
- Commit: f373c141265e0fe0d0fcf18c657bb2f9d8178585
- Review date: 2026-11-30

## Build and run

Environment: .NET SDK 10.0.401, Windows.

Followed the solution checks in `docs/integration.md`.

**Run 1: original clone path (local folder path contained spaces and an apostrophe)**
- `dotnet build HomeServiceBookingPlatform.slnx`: succeeded
- `dotnet test HomeServiceBookingPlatform.slnx --nologo`: 764 total, 173 passed, 591 failed, 0 skipped

**Run 2: same commit, folder renamed to a path with no spaces or apostrophe**
- `dotnet test HomeServiceBookingPlatform.slnx --nologo`: 764 total, 764 passed, 0 failed, 0 skipped

The failures in Run 1 were caused by my local folder path, not by their code. No files in their project were changed.

**Live walkthrough:** To do.

## Confirmed findings

To do.

## Considered and rejected

To do.

## Skill and agent updates

To do.

## Confirmed by

To do.
