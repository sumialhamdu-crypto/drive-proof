DriveProof is a blockchain-based reputation system for ride-sharing and transport services. It provides a decentralized platform where passengers can rate drivers, and drivers can build trustworthy reputations that persist across different platforms and services.

## Features

### Core Functionality
- **Driver Registration**: Drivers can register their profiles on-chain
- **Passenger Rating System**: Passengers can submit ratings and reviews for completed rides
- **Reputation Tracking**: Automatic calculation of driver reputation scores
- **Trip Management**: Basic trip logging and validation
- **Anti-Spam Protection**: Prevents duplicate ratings and spam submissions
- **Transparency**: All ratings and reputation data are publicly verifiable

### Key Benefits
- **Cross-Platform Compatibility**: Reputation follows drivers across different ride-sharing platforms
- **Immutable Records**: Ratings cannot be deleted or manipulated
- **Transparent Scoring**: Open algorithm for reputation calculation
- **Decentralized Trust**: No single entity controls the reputation system

## Smart Contract Architecture

### Data Structures

#### Driver Profile
```clarity
{
  name: (string-ascii 50),
  license-number: (string-ascii 20),
  registration-block: uint,
  is-active: bool,
  total-trips: uint,
  total-rating-points: uint,
  rating-count: uint
}
```

#### Trip Record
```clarity
{
  driver: principal,
  passenger: principal,
  trip-id: uint,
  start-block: uint,
  end-block: uint,
  fare-amount: uint,
  is-completed: bool,
  is-rated: bool
}
```

#### Rating Entry
```clarity
{
  trip-id: uint,
  rating: uint,
  review: (string-ascii 200),
  rating-block: uint,
  passenger: principal
}
```

## Contract Functions

### Public Functions

#### Driver Management
- `register-driver(name, license-number)` - Register a new driver
- `update-driver-status(active)` - Enable/disable driver profile
- `get-driver-info(driver)` - Retrieve driver profile information

#### Trip Management
- `create-trip(passenger, fare-amount)` - Create a new trip record
- `complete-trip(trip-id)` - Mark a trip as completed
- `cancel-trip(trip-id)` - Cancel an ongoing trip

#### Rating System
- `submit-rating(trip-id, rating, review)` - Submit rating for completed trip
- `get-trip-rating(trip-id)` - Get rating details for a trip
- `get-driver-reputation(driver)` - Calculate driver's current reputation score

#### Query Functions
- `get-trip-details(trip-id)` - Get complete trip information
- `get-driver-trip-count(driver)` - Get total trips for a driver
- `is-trip-rated(trip-id)` - Check if trip has been rated

### Read-Only Functions
- `calculate-reputation-score(driver)` - Calculate reputation percentage
- `get-average-rating(driver)` - Get driver's average rating
- `is-driver-registered(driver)` - Check driver registration status

## Usage Examples

### Register as a Driver
```clarity
(contract-call? .drive-proof register-driver "John Smith" "DL123456789")
```

### Create a Trip
```clarity
(contract-call? .drive-proof create-trip 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u5000000)
```

### Submit a Rating
```clarity
(contract-call? .drive-proof submit-rating u1 u4 "Great driver, very professional!")
```

### Check Driver Reputation
```clarity
(contract-call? .drive-proof get-driver-reputation 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## Error Codes

- `err-not-authorized (u401)` - Caller not authorized for this action
- `err-driver-not-found (u404)` - Driver not registered in system
- `err-trip-not-found (u405)` - Trip ID does not exist
- `err-trip-not-completed (u406)` - Cannot rate incomplete trip
- `err-already-rated (u407)` - Trip has already been rated
- `err-invalid-rating (u408)` - Rating must be between 1-5
- `err-driver-inactive (u409)` - Driver profile is disabled
- `err-invalid-passenger (u410)` - Invalid passenger for trip
- `err-trip-not-active (u411)` - Trip is not in active state

## Security Considerations

1. **Single Rating Per Trip**: Each trip can only be rated once by the passenger
2. **Passenger Verification**: Only the trip passenger can submit ratings
3. **Driver Authorization**: Only registered drivers can create trips
4. **Immutable Records**: Ratings and trip records cannot be modified after creation
5. **Input Validation**: All inputs are validated for type and range

## Development

### Prerequisites
- Clarinet CLI
- Node.js (for tests)
- Stacks blockchain knowledge

### Setup
```bash
clarinet new drive-proof
cd drive-proof
clarinet contract new drive-proof
clarinet check
```

### Testing
```bash
clarinet test
```

## Future Enhancements

- Integration with payment systems
- Dispute resolution mechanism
- Driver performance analytics
- Geographic reputation tracking
- Multi-language support for reviews

## License

MIT License - See LICENSE file for details

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

---

**Note**: This is a demonstration smart contract for educational purposes. Always audit thoroughly before deploying to mainnet.