# FileMint App Store Submission Checklist

## Signing

- Set the Apple Developer Team on `FileMint` and `FileMintFinderExtension`.
- Register these bundle IDs in the Apple Developer portal:
  - `com.jianpingzhou.FileMint`
  - `com.jianpingzhou.FileMint.FinderExtension`
- Confirm neither target adds an App Group entitlement; configuration synchronization does not require a shared container.

## Archive

1. Select the `FileMint` scheme.
2. Choose `Any Mac` or a generic macOS destination.
3. Product > Archive.
4. Validate the archive in Organizer.
5. Upload to App Store Connect.

## Manual QA

- Enable the Finder extension from FileMint.
- On a clean install, grant the Home folder from the first-launch setup prompt.
- Confirm right-click creation works in Desktop, Documents, Downloads, and at least one nested project folder after the single Home folder grant.
- Add a normal folder and create txt, md, py, html, docx, pptx, and xlsx files from Finder.
- Use `Custom Extension...` in Finder and create an uncommon extension such as `.toml`.
- Confirm duplicate creation uses numbered names.
- Confirm reveal/open behavior follows the app setting.
- Revoke a folder grant and confirm FileMint reports a useful error instead of failing silently.
- Test light and dark mode.
- Test a clean install with no existing defaults.

## App Privacy

- Data collection: none.
- Tracking: no.
- Required reason API: UserDefaults with reason `1C8F.1`; the app and extension use independent stores and synchronize configuration with distributed notifications.

Apple references:

- https://developer.apple.com/documentation/bundleresources/privacy-manifest-files
- https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api
