## Overview

This PR introduces the art therapy coordinator smart contract enabling certified art therapists to connect with clients seeking creative healing approaches through secure, transparent coordination.

## Changes

### Smart Contract: art-therapy-coordinator

A comprehensive Clarity smart contract (484 lines) managing the complete art therapy ecosystem:

**Core Features:**
- Art therapist registration with credential verification
- Client registration and therapist matching
- Session scheduling and coordination
- Progress tracking and portfolio development
- Therapeutic resource library
- Feedback and rating system

**Key Functions:**
- `register-therapist`: Register with credentials and specializations (trauma, anxiety, depression, child therapy, group therapy, grief)
- `verify-therapist`: Contract owner verifies therapist credentials
- `register-client`: Clients register with therapeutic needs
- `match-with-therapist`: Match clients with verified therapists
- `set-availability`: Therapists set available session slots
- `schedule-session`: Book therapy sessions
- `complete-session`: Document completed sessions with encrypted notes
- `update-progress`: Track client therapeutic progress
- `add-portfolio-entry`: Document artwork created during therapy
- `submit-feedback`: Clients rate and provide feedback on sessions
- `add-resource`: Therapists contribute therapeutic techniques
- `mark-resource-helpful`: Community upvotes useful resources
- `cancel-session`: Cancel scheduled sessions when needed
- `update-therapist-availability`: Control overall availability status

**Data Structures:**
- Art therapists with credentials, license tracking, and ratings
- Client profiles with needs and matched therapist
- Therapy sessions with status tracking and encrypted notes
- Client progress tracking with goals and milestones
- Art portfolio entries documenting creative work
- Therapeutic resource library
- Session feedback and ratings
- Therapist availability scheduling

**Privacy & Security:**
- Session notes stored as cryptographic hashes
- Client progress information protected
- Portfolio reflections encrypted
- Feedback stored with privacy
- Therapeutic relationship confidentiality maintained

**Credential Management:**
- License number tracking
- Expiration date enforcement
- Verification workflow
- Specialization matching

## Testing

Contract passes `clarinet check` with valid syntax (27 warnings for unchecked input parameters are expected).

## Benefits

- Expands access to qualified art therapy services
- Ensures therapist credential verification
- Protects client privacy and confidentiality
- Tracks therapeutic progress systematically
- Builds shared knowledge base for therapeutic techniques
- Provides transparent feedback and ratings
- Supports creative healing approaches
- Enables evidence-based outcome tracking
