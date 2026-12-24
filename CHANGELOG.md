## [Unreleased]

## [0.2.0] - 2026-12-24

- Fix users without permission being able to run arbitrary SQL via `POST queries/run`. They can now run only saved queries; the submitted SQL and data source are replaced with the saved ones

## [0.1.3] - 2026-11-24

- Fix row_limit not applied with blazer 3.5+ (results are fetched without an Accept header)

## [0.1.0] - 2023-11-09

- Initial release
