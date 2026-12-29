# Change Log

This file contains all the notable changes done to the Ballerina CSV Data package through the releases.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/), and this project adheres to 
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## Unreleased

### Fixed
- [[#9412] Honor the configured line terminator when parsing, recovering from errors and reporting error locations](https://github.com/ballerina-platform/ballerina-library/issues/9412)
- [[#9789] Keep the following rows and log the rejected row when fail-safe recovery goes past the first 1024 characters, and fix a hang when recovery reaches the end of a read](https://github.com/ballerina-platform/ballerina-library/issues/9789)
- [[#9413] Preserve carriage returns inside quoted CSV fields and headers](https://github.com/ballerina-platform/ballerina-library/issues/9413)
- [[#9792] Fix CSV parsing of numbers with an explicit positive exponent](https://github.com/ballerina-platform/ballerina-library/issues/9792)

## [1.0.1] - 2026-10-16

### Changed
- [[#9301] Regroup standard library packages under new Area categories](https://github.com/ballerina-platform/ballerina-library/issues/9301)

## [1.0.0] - 2026-10-08

### Added
- [[#9274] Add package icon for the stdlib packages missing a logo in the Integration Store](https://github.com/ballerina-platform/ballerina-library/issues/9274)

### Changed
- [[#9132] Updated Keywords and Reformat README for Connector Store Discoverability](https://github.com/ballerina-platform/ballerina-library/issues/9132)
- [[#9132] Corrected Name/CSV keyword](https://github.com/ballerina-platform/ballerina-library/issues/9132)
- Update the Java platform to 25
- Upgrade Gradle to 9.5.1 and the Ballerina Gradle plugin to 4.0.0

## [0.8.2] - 2026-02-25

### Added
- [Implement a fail-safe mechanism for CSV parsing](https://github.com/ballerina-platform/ballerina-library/issues/8465)
