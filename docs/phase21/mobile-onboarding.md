# Android onboarding and staged release

## Phase 21.5
Use the approved reference screens for the dashboard hierarchy, medication cards, and navigation. Support four palettes, both brightness modes, both languages, and text size settings. Use empty states when there are no real records. Keep synthetic clinical records out of the normal registration path.

## Phase 21.75
Ask for a public role before registration. The local preview uses a test identifier, never a real national ID. It creates an unverified local profile, without granting server permissions. Show the relevant verification steps and their outstanding status.

| Role | Verification path to prepare |
| --- | --- |
| Patient | Personal identity through an approved identity provider |
| Physician | Personal identity, professional registration and licence |
| Pharmacist | Personal identity, professional registration and applicable licence |
| Pharmacy administrator | Personal identity, pharmacy licence and proof of affiliation |
| Industry representative | Personal identity, company licence and proof of representation |
| Researcher | Personal identity and institutional affiliation |
| Content, AI and system administrators | Provisioning by an authorised owner outside public registration |

## Later phases
22: Android-to-server integration and role-specific evaluation of cited answers from the selected pharmacovigilance text using test accounts.
23: Server-side access enforcement, account isolation, owner MFA, audit logs, and role previews using test accounts. Use the common sign-in screen for the owner.
24: Phone verification and approval of the authoritative sources for identity and professional status.
25: Integrate only authorised institutional endpoints, handle review and expiry.
26: End-to-end verification and limited release.

Complete phases 21.5 and 21.75 and deliver a fresh APK before seeking approval for phase 22.
