A blockchain-based peer mentorship platform where participants earn credits for providing mentorship and spend credits to receive mentorship. Built on Stacks blockchain using Clarity smart contracts.

## Overview

Mentorix creates an incentivized ecosystem for knowledge sharing and professional development. Mentors earn credits for successful mentoring sessions, while mentees spend credits to access quality mentorship opportunities.

## Core Features

### 🎯 Mentor Registration
- Register as a mentor with expertise areas
- Set hourly rates and availability
- Build reputation through successful sessions

### 🎓 Mentorship Sessions
- Book sessions with qualified mentors
- Automatic credit transfers upon completion
- Rating and feedback system

### 💰 Credit System
- Earn credits by providing mentorship
- Spend credits to receive mentorship
- Admin controls for initial credit distribution

### 📊 Reputation Management
- Track mentor success rates
- Session completion statistics
- User feedback and ratings

## Smart Contract Functions

### Mentor Management
- `register-mentor`: Register as a mentor with expertise
- `update-mentor-status`: Enable/disable availability
- `get-mentor-info`: Retrieve mentor details

### Session Management
- `create-session`: Book a mentorship session
- `complete-session`: Mark session as completed
- `cancel-session`: Cancel pending sessions
- `rate-session`: Provide session feedback

### Credit System
- `mint-credits`: Admin function to distribute credits
- `transfer-credits`: Send credits between users
- `get-balance`: Check user credit balance

### Analytics
- `get-user-stats`: View user statistics
- `get-mentor-rating`: Check mentor ratings
- `get-session-history`: View session records

## Installation

```bash
# Clone the repository
git clone <repository-url>
cd mentorix

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

## Testing

```bash
# Run tests
clarinet test

# Run specific test file
clarinet test tests/mentorix_test.ts
```

## Usage

### Register as a Mentor
```clarity
(contract-call? .mentorix register-mentor 
  (list "blockchain" "smart-contracts" "defi") 
  u50  ;; hourly rate in credits
  "Blockchain expert with 5 years experience")
```

### Book a Session
```clarity
(contract-call? .mentorix create-session 
  'ST1MENTOR123 ;; mentor principal
  u2           ;; duration in hours
  "Need help with smart contract development")
```

### Complete and Rate Session
```clarity
(contract-call? .mentorix complete-session u1) ;; session ID
(contract-call? .mentorix rate-session u1 u5)  ;; 5-star rating
```

## Project Structure

```
mentorix/
├── contracts/
│   └── mentorix.clar          # Main smart contract
├── tests/
│   └── mentorix_test.ts       # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Contract Architecture

The Mentorix smart contract implements:
- **State Management**: User profiles, sessions, and balances
- **Access Control**: Admin-only functions and user permissions
- **Event Logging**: Session creation, completion, and rating events
- **Error Handling**: Comprehensive error codes and validation
- **Data Integrity**: Consistent state updates and validation

## Error Codes

- `err-owner-only` (u100): Only contract owner can call this function
- `err-not-found` (u101): Resource not found
- `err-insufficient-balance` (u102): Not enough credits
- `err-unauthorized` (u103): User not authorized for this action
- `err-invalid-input` (u104): Invalid input parameters
- `err-session-not-pending` (u105): Session is not in pending state
- `err-mentor-not-available` (u106): Mentor is not available
- `err-already-exists` (u107): Resource already exists

## Development

Built with:
- **Clarity**: Smart contract language for Stacks
- **Clarinet**: Development and testing framework
- **TypeScript**: Testing and tooling
- **Vitest**: Test runner

## License

MIT License - see LICENSE file for details

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## Support

For questions and support, please open an issue in the GitHub repository.