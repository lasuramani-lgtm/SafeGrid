SafeGrid is a decentralized public safety monitoring system that leverages IoT sensors and blockchain technology to detect, report, and manage environmental hazards in real-time. The system creates a transparent, immutable record of safety incidents while enabling community-driven hazard management.

## 🌟 Overview

SafeGrid transforms public safety monitoring by:
- **Decentralized Detection**: IoT sensors automatically detect environmental hazards
- **Blockchain Transparency**: All incidents are recorded immutably on the Stacks blockchain
- **Community Response**: Citizens can report, verify, and resolve safety issues
- **AI Integration**: Smart algorithms process sensor data for accurate hazard classification

## 🚀 Features

### Core Functionality
- **Hazard Registration**: Register and manage IoT sensors across geographical areas
- **Incident Reporting**: Automated and manual hazard reporting system
- **Severity Classification**: Multi-level hazard severity (LOW, MEDIUM, HIGH, CRITICAL)
- **Status Tracking**: Real-time incident status management (PENDING, VERIFIED, RESOLVED)
- **Community Verification**: Crowdsourced incident verification system
- **Reward System**: Incentivize accurate reporting and quick resolution

### Hazard Types Supported
- Environmental (Air Quality, Radiation, Chemical Spills)
- Infrastructure (Road Damage, Bridge Issues, Power Outages)
- Security (Suspicious Activities, Emergency Situations)
- Weather (Flooding, Storm Damage, Extreme Temperatures)
- Traffic (Accidents, Road Closures, Congestion)

## 🏗️ Architecture

### Smart Contract Structure
```
SafeGrid Contract
├── Data Structures
│   ├── Sensors (ID, Location, Type, Status)
│   ├── Incidents (ID, Location, Severity, Status, Timestamp)
│   └── Verifications (Incident ID, Verifier, Confidence)
├── Core Functions
│   ├── Sensor Management
│   ├── Incident Reporting
│   ├── Community Verification
│   └── Status Updates
└── Governance
    ├── Parameter Updates
    └── Emergency Controls
```

## 📋 Contract Specifications

### Data Types
- **Principal**: User addresses and contract principals
- **UInt**: Numeric IDs, timestamps, coordinates, and counters
- **String**: Hazard descriptions and location names
- **Buffers**: Cryptographic hashes and sensor data

### Key Maps
- `sensors`: Sensor registry with location and status
- `incidents`: Incident database with full metadata
- `incident-verifications`: Community verification records
- `user-stats`: User contribution tracking

### Error Codes
- `u100`: Unauthorized access
- `u101`: Sensor not found
- `u102`: Incident not found
- `u103`: Invalid parameters
- `u104`: Already exists
- `u105`: Invalid status transition

## 🛠️ Installation & Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) for testing
- [Stacks CLI](https://github.com/blockstack/stacks-cli) for deployment

### Local Development
```bash
# Clone and setup
cd SafeGrid
clarinet check
clarinet test

# Run development environment
clarinet integrate
```

### Testing
```bash
# Run all tests
npm test

# Run specific test suites
clarinet test tests/safe-grid_test.ts
```

## 🎯 Usage Examples

### Register a New Sensor
```clarity
(contract-call? .safe-grid register-sensor 
  "Air Quality Monitor" 
  u4051200 u-7380000  ;; Latitude/Longitude * 100000
  "environmental")
```

### Report a Hazard
```clarity
(contract-call? .safe-grid report-incident
  u1                    ;; Sensor ID
  "Air quality exceeded safe levels"
  "environmental"
  "high")
```

### Verify an Incident
```clarity
(contract-call? .safe-grid verify-incident
  u1                    ;; Incident ID
  u85)                  ;; Confidence level (0-100)
```

## 🔐 Security Features

- **Multi-signature validation** for critical operations
- **Rate limiting** to prevent spam reporting
- **Reputation system** to weight verifications
- **Emergency pause** functionality for system maintenance

## 🌍 Real-World Applications

### Smart Cities
- Integrated with city infrastructure for comprehensive monitoring
- Real-time alerts to emergency services
- Predictive maintenance scheduling

### Disaster Response
- Early warning systems for natural disasters
- Coordinated emergency response protocols
- Resource allocation optimization

### Environmental Monitoring
- Continuous air and water quality tracking
- Pollution source identification
- Long-term environmental trend analysis

## 📊 Token Economics

### Rewards Structure
- **Reporting Rewards**: 10-50 tokens per verified incident
- **Verification Rewards**: 5-25 tokens per accurate verification
- **Sensor Operation**: 100-500 tokens per month for active sensors

### Governance
- Token holders can propose system parameter changes
- Voting mechanism for important protocol decisions
- Transparent treasury management

## 🛣️ Roadmap

### Phase 1 (Current)
- [x] Core smart contract development
- [x] Basic sensor registration and incident reporting
- [x] Community verification system

### Phase 2
- [ ] Mobile application for citizen reporting
- [ ] IoT sensor SDK and hardware partnerships
- [ ] Advanced AI hazard classification

### Phase 3
- [ ] Cross-chain interoperability
- [ ] Government API integrations
- [ ] Global expansion and localization

## 🤝 Contributing

We welcome contributions from the community! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

### Development Process
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🔗 Links

- **Documentation**: [docs.safegrid.io](https://docs.safegrid.io)
- **API Reference**: [api.safegrid.io](https://api.safegrid.io)
- **Community**: [Discord](https://discord.gg/safegrid)
- **Twitter**: [@SafeGridIO](https://twitter.com/SafeGridIO)

## ⚠️ Disclaimer

SafeGrid is experimental software. Users should exercise caution and conduct their own research before deploying in production environments. The system is not a substitute for official emergency services.

---

Built with ❤️ for a safer world using Stacks blockchain and Clarity smart contracts.