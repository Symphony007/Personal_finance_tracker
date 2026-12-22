# Koshya — Product Vision & Requirements

Document type: Product brief and requirements context
Status: Living document — update as product decisions are made
Purpose: Give Claude a complete understanding of Koshya without prescribing its technical architecture.

> Note added later: the technical decisions in `KOSHYA_HLD.md` marked "Decided" (Flutter, Android only, local-first, and so on) override section 12 ("What is deliberately left open") below.

## 1. What is Koshya?

Koshya is a personal finance and wealth-tracking application. Its purpose is to help people understand where their money goes, what money comes in, how their spending changes over time, and eventually what their overall financial position looks like.

The initial product is a personal-use mobile application. It should be useful to its creator first, with the possibility of sharing it with a small group of friends. It should be designed thoughtfully enough that it could eventually grow into a polished public product distributed through an app store.

Koshya should not feel like a basic spreadsheet or a generic expense tracker. It should feel like a carefully designed, dependable personal finance companion.

The product should prioritise clarity, trust, simplicity, speed, privacy, and a genuinely good user experience.

## 2. Product goals

The main goals are:
- Make recording income and expenses quick and effortless.
- Give users a clear understanding of money spent and money received.
- Present useful daily, monthly, and category-level financial summaries.
- Reduce the effort required to maintain transaction records.
- Use intelligent assistance where it genuinely saves time.
- Keep core financial information available locally and offline.
- Protect private financial and message data.
- Build a foundation that can grow into broader wealth tracking.
- Avoid unnecessary complexity and features that do not improve the product.

## 3. Current product scope

The initial version should focus on the following capabilities.

### 3.1 First launch and account experience
- A polished splash screen.
- A simple, well-designed onboarding experience where useful.
- Login and signup if they are genuinely needed for the chosen initial use case.
- Appropriate session persistence.
- Clear account recovery and account deletion behaviour if accounts are implemented.
- The first version should be usable for personal local use without requiring a hosted service or paid account.

Do not introduce authentication or cloud infrastructure merely because finance apps commonly have them. Evaluate whether they are necessary for the first release.

### 3.2 Transaction management

Users should be able to:
- Add a transaction.
- Choose the transaction date.
- Enter an amount.
- Specify whether it is money spent or money received.
- Select a payment method, initially Cash or UPI.
- Select an existing category when one is available.
- Add an optional description or note.
- When the category collection is still empty, add the first expense without being forced to choose from a preloaded category list. Koshya should use the expense details and the user's description to suggest an appropriate reusable category.
- Show the suggested category as part of the transaction form and make it easy to change or create/name one manually. When the match is clear, do not add an unnecessary separate confirmation step: saving the transaction should also save and reuse the selected category.
- If there is not enough information to determine a category, allow the transaction to be saved as needing categorisation rather than silently assigning it to a generic category.
- View recent transactions.
- Expand the recent transaction section to see the full history.
- Edit and delete transactions.
- Review and correct automatically detected transactions.

Adding a transaction should be quick, intuitive, and require as little friction as possible.

### 3.3 Money spent and money received

A major product requirement is to keep money spent and money received clearly separate throughout the experience.

Do not combine income and expenses into one ambiguous total.

The interface should make it easy to understand:
- Total money spent.
- Total money received.
- Net cash flow, when useful.
- Transaction history.
- Category-wise expenditure.
- Money moved between a user's own accounts, if account/transfer tracking is introduced.

Use one coherent financial record system if that is the best design, but preserve the distinction between different financial events.

Consider the correct treatment of:
- Expenses.
- Income.
- Transfers between a user's own accounts.
- Refunds.
- Reversed or failed payments.
- Bank fees and charges.

For example, moving money from one personal account to another should not accidentally appear as new income or new spending. Refunds and reversals should not distort spending reports.

Recommend a sensible model and explain the trade-offs before finalising it.

### 3.4 Spending charts and analytics

The application should provide a chart showing spending across individual days.

Requirements:
- Daily spending should be visible.
- Users should be able to navigate between months using previous/next arrows.
- The monthly view should begin from the user's first recorded transaction date or first relevant day of use, rather than misleadingly implying that earlier data exists.
- Monthly and category-level summaries should be easy to understand.
- Income should be represented separately from expenditure.
- Empty states should explain when there is no data.
- Charts should remain readable and useful with very little or a large amount of transaction data.

The analytics experience should be informative without overwhelming the user.

### 3.5 Dynamic, User-Grown Categories

Koshya must start with no preloaded categories. On first launch, the category collection should be empty: do not seed a fixed list of default expense categories, and do not create a default Other category.

Categories should emerge naturally from the user's actual spending activity.

#### How categories grow

When a user adds an expense:
1. Koshya considers the transaction details, merchant information when available, and the user's description or note.
2. It checks whether one of the user's already-saved categories is an appropriate match.
3. If a suitable category exists, Koshya suggests and reuses it rather than creating another category.
4. If no suitable category exists, Koshya proposes a new, reusable category based on what the expense represents.
5. Show the proposed category in the transaction form so the user can change it before saving. When the match is clear, saving the transaction should also create or reuse the category; do not add a separate confirmation step just for the category.
6. Once saved with a transaction, the category remains permanent and becomes available as a quick choice for future transactions.

For example, when the user records Dinner with friends, Koshya might suggest Food & Dining. The suggested category appears selected in the transaction form and the user can change it. When the user saves the transaction, Koshya creates Food & Dining if it does not already exist, saves it permanently, and makes it available for future transactions. Dinner with friends is the transaction description; Food & Dining is the reusable category. Do not create a separate category for every individual purchase.

#### Fast access during transaction entry

Previously created categories must be easy to find and choose while adding another transaction.

The experience should:
- Show the user's saved categories as quick-select options.
- Give useful priority to recently used and/or frequently used categories.
- Make the full category collection accessible without making the add-transaction flow cluttered.
- Reuse an existing category whenever it is a good fit.
- Allow the user to correct a category suggestion.

Claude should recommend the most suitable interaction pattern, such as quick-select chips, a compact category picker, or another clear approach.

#### Persistence and category management
- Once created, a category remains saved and available across app sessions.
- Do not remove or hide a category merely because it has not been used recently.
- Categories should remain available for future transactions unless the user explicitly chooses to rename, archive, or delete them.
- Renaming or removing a category must not silently damage historical transaction records. Propose a safe way to handle transactions already assigned to it.
- Avoid duplicate or near-duplicate categories. Category matching and naming should remain consistent over time.
- The user should remain in control and be able to edit category names and correct assignments.

#### When the category is unclear

If the description or transaction details are insufficient to infer a sensible category:
- Do not invent a category with false confidence.
- Do not silently create an Other category.
- Allow the transaction to be saved as uncategorised or marked Needs category.
- Make it easy to assign an existing category or create a new one later.

The initial empty state should explain that categories will appear as the user records expenses. The category system should feel personal and become more useful over time, rather than presenting everyone with the same generic list.

Apply the same gradual, reusable approach to income categories if income categorisation is included, while keeping income and expense categories appropriately distinct.

### 3.6 Intelligent expense analysis

Koshya should eventually help users understand their spending rather than simply display totals.

Potential capabilities:
- Identify recurring spending patterns.
- Highlight frequent small purchases.
- Identify microtransactions, particularly transactions below ₹50.
- Show how small transactions accumulate over time.
- Highlight unusual changes in spending.
- Provide useful, understandable observations.
- Suggest areas the user may want to review.

Do not label an expense as wasteful merely because it is small or frequent. The system should distinguish observed patterns from assumptions about the user's priorities.

Insights should be transparent, useful, and non-judgmental.

## 4. Smart Transaction Detection — Future Feature

One of the major planned features is automatic transaction detection, particularly for UPI and bank transaction alerts.

### 4.1 Intended experience

When a supported bank or payment alert arrives, Koshya should be able to identify that it may represent a financial transaction.

For example, a transaction alert may indicate that ₹450 was debited.

Koshya should attempt to extract only the relevant information, such as:
- Amount.
- Whether money was debited or credited.
- Transaction date, when available.
- Merchant or counterparty, when available.
- Transaction reference, when available.

It should then ask the user what the transaction was for.

Example:

A user receives a ₹450 debit alert. Koshya presents a notification or shows a pending item when the application is opened:

"What did you spend ₹450 on?"

The user writes: "Dinner with friends."

Koshya checks the user's existing categories first. If a suitable category already exists, it reuses it; otherwise it suggests a new reusable category such as Food & Dining. The suggested category appears in the transaction review and can be edited. When the user confirms the transaction, the category is saved permanently if it is new, and becomes a quick choice for future transactions.

### 4.2 User control
- Automatic detection must be optional.
- The user must understand and consent to any sensitive permissions.
- The user must be able to disable detection.
- Users should be able to postpone, dismiss, edit, or review detected transactions.
- Unconfirmed detections should remain separate from confirmed financial records.
- Do not repeatedly interrupt the user.
- Consider a Transaction Review Inbox where several pending detections can be reviewed together.

### 4.3 Privacy requirements

Privacy is a fundamental product requirement.

Koshya must not collect or upload an entire SMS inbox.

It should process only supported financial transaction messages, using local filtering and parsing wherever possible. Only the minimum necessary extracted transaction information should be used for subsequent processing.

Never collect unrelated personal conversations, OTPs, contact information, or unrelated message content.

Do not claim that operating-system permissions automatically restrict access to bank messages only. Investigate the actual platform permission model.

### 4.4 Platform limitations

The experience may differ between Android and iOS.

Investigate what each platform actually permits before designing or implementing this feature.

Android SMS access may require sensitive permissions and approval under app distribution policies. iOS does not provide ordinary apps with unrestricted access to the user's SMS inbox.

If automatic access is unavailable, consider practical alternatives such as:
- Sharing a transaction message into Koshya.
- Importing a supported statement.
- Manual transaction entry.
- Other genuinely free and privacy-conscious input methods.

Do not promise identical automatic detection on every platform.

## 5. AI and intelligence requirements

AI should improve the product, not become a dependency that makes basic features expensive or unreliable.

For transaction categorisation:
1. The category collection starts empty; no generic categories are preloaded.
2. The user enters an expense description or provides context for a detected transaction.
3. Koshya checks the user's saved categories for a suitable match.
4. If a suitable category exists, Koshya suggests and reuses it.
5. If no suitable category exists, Koshya proposes a new reusable category.
6. The suggested category is shown in the transaction form and can be edited. When the match is clear, saving the transaction should create or reuse the category as part of the normal save flow, without a separate category-confirmation step.
7. Saved categories become quick-select choices during future transaction entry, with recently used and/or frequently used categories easy to access.
8. If there is not enough information, the transaction can remain uncategorised until the user assigns a category.
9. Category decisions should remain consistent over time; do not create near-duplicates or a new category for every individual expense.

For spending analysis, the application may analyse locally stored transaction history to identify patterns and generate useful insights.

AI must not be allowed to invent financial records or silently change confirmed transactions.

Provide deterministic fallback behaviour when intelligent processing is unavailable.

## 6. Design philosophy and visual direction

This is one of the most important parts of Koshya.

The application should have a distinctive, polished, premium visual identity.

### 6.1 Overall aesthetic

The desired direction is:
- Minimal and sophisticated.
- Clean, immersive, and calm.
- Inspired by the refinement and fluidity of Apple's interface design.
- Subtle liquid-glass influences where they improve the experience.
- Thoughtful use of depth, translucency, contrast, and layering.
- Strong visual hierarchy.
- Consistent and intentional spacing.
- Custom-feeling components rather than generic templates.

The interface should not look like an automatically generated app template or a collection of unrelated UI components.

Do not blindly copy Apple's interface. Use it as an inspiration for quality, restraint, polish, and interaction design.

### 6.2 Visual consistency

Establish a coherent design language covering:
- Colour palette.
- Typography.
- Font sizes and weights.
- Spacing scale.
- Component dimensions.
- Corner radii.
- Borders and dividers.
- Shadows and depth.
- Icons.
- Charts and data visualisation.
- Light and dark appearance, if appropriate.

Do not select colours, typography, or component styles independently for every screen.

Every screen should feel like part of the same product.

Avoid random unapproved gradients, neon, or clutter. *(Amended 2026-12-23, v5: the owner approved the dark-first flat editorial glass aesthetic from `docs/design_reference/figma_export.txt`, including subtle ambient drift glow, cached paper grain, frosted `KGlass` overlays, `KTopFade`, and an `InstrumentSerif` hero amount with `Geist` fallback for `₹`.)*

### 6.3 Animations and interactions
- Use subtle micro-animations.
- Prioritise smooth scrolling.
- Use transitions to communicate changes in state.
- Give animations a clear purpose.
- Avoid animation simply for visual spectacle.
- Ensure animations do not make the interface slower or less accessible.
- Consider performance on low-end as well as high-end devices.

### 6.4 Usability

The application should be easy to understand without instructions.
- Common actions should be easy to reach.
- Adding a transaction should be fast.
- Important financial numbers should be immediately understandable.
- Empty, loading, error, and success states should be designed intentionally.
- Controls should have clear touch targets.
- Avoid unnecessary navigation depth.
- Prioritise readability and accessibility.

## 7. Product quality expectations

Koshya should be:
- Reliable: financial records must not silently disappear or become inconsistent.
- Fast: common actions should feel immediate.
- Offline-capable: core operations should work without an internet connection.
- Private: sensitive financial data should be protected.
- Maintainable: the product should be easy to improve over time.
- Consistent: similar interactions should behave similarly.
- Extensible: future features should not require rebuilding the entire product.

Financial calculations must be accurate. Evaluate appropriate monetary precision and storage practices.

Do not sacrifice reliability for visual effects.

## 8. Strict zero-cost requirement

This is a critical project constraint.

For the foreseeable future, Koshya must be developed and usable without mandatory paid APIs, paid hosting, paid infrastructure, or recurring software subscriptions.

Prefer:
- Free and open-source software.
- Free development tools.
- Local device storage.
- On-device processing.
- Offline-first functionality.
- Libraries with permissive and compatible licences.
- Tools that do not require paid accounts or usage-based billing.

Avoid:
- Paid API dependencies.
- Paid AI inference APIs.
- Paid cloud hosting.
- Paid database hosting.
- Mandatory subscriptions.
- Services that become unusable when a trial ends.
- Hidden usage charges.
- Architecture that requires a recurring payment just to run the core application.

Do not assume that a free tier is permanently free. Investigate quotas, limits, terms, licensing, and the possibility of future charges.

The application should not make unnecessary external network requests.

AI functionality must be evaluated against this constraint. Prefer a genuinely local, offline-capable approach if practical. If a useful AI capability cannot be delivered under the zero-cost requirement, explain the limitation and propose a non-AI or optional future alternative. Do not quietly introduce a paid service.

The zero-cost constraint applies to development and operation for now. If a future feature appears to require paid infrastructure, present it as an optional future decision and obtain approval before introducing it.

## 9. Development stages and priorities

### Stage 1 — Product exploration and design
- Understand the product requirements.
- Identify missing details and contradictions.
- Explore design directions.
- Establish the visual identity.
- Design the primary user journeys.
- Build a polished interactive prototype.
- Use mock data initially.
- Review the experience before committing to implementation choices.

### Stage 2 — Core application
- Implement the approved screens and interactions.
- Implement transaction management.
- Implement income and expense separation.
- Implement categories.
- Implement charts and analytics.
- Implement reliable local persistence.
- Ensure core features work offline.

### Stage 3 — Intelligence
- Develop intelligent transaction categorisation.
- Explore local processing options.
- Introduce spending insights.
- Investigate Smart Transaction Detection.
- Add the pending transaction review experience.

### Stage 4 — Refinement
- Test data integrity.
- Improve performance.
- Test on different devices.
- Improve accessibility.
- Review privacy and security.
- Polish interactions and animations.

### Stage 5 — Future expansion

Only after the core application is reliable, explore:
- Cloud synchronisation, if it can be introduced without violating the cost requirement.
- Sharing with more users.
- Wealth tracking.
- Investment and portfolio overview.
- Financial goals and budgeting.
- More advanced financial reports.
- Desktop application support.
- Public distribution through app stores.

## 10. Future product vision

Koshya should eventually grow beyond a basic expense tracker.

Potential future directions include:
- Personal wealth overview.
- Net worth tracking.
- Investment tracking.
- Mutual fund and stock portfolio tracking.
- Financial goal management.
- Budget planning.
- More advanced spending intelligence.
- Cross-device usage.
- Desktop support.

These are long-term possibilities, not requirements for the first release.

Do not let future ambitions make the initial application unnecessarily complicated.

## 11. Product decision principles

When making product recommendations:
1. Prioritise the actual user problem over adding features for the sake of having more features.
2. Keep the first version focused.
3. Prefer simplicity when two approaches provide comparable value.
4. Treat privacy and zero cost as fundamental constraints.
5. Do not assume a cloud service, AI API, or paid dependency is acceptable.
6. Distinguish current requirements from future possibilities.
7. Explain meaningful trade-offs.
8. Identify platform limitations early.
9. Avoid overengineering.
10. Keep the product coherent as it grows.

## 12. What is deliberately left open?

The product owner wants Claude to exercise independent technical judgement.

Do not treat any particular framework, database, backend, state-management library, AI model, navigation solution, or architectural pattern as mandatory unless the product owner explicitly approves it.

Evaluate appropriate technologies against:
- The zero-cost requirement.
- Offline operation.
- Privacy.
- Performance.
- Maintainability.
- Platform compatibility.
- Development complexity.
- Long-term flexibility.

Recommend an approach, explain why it fits, identify disadvantages, and wait for approval before making major irreversible decisions.

The product requirements in this document describe the desired experience and outcomes. They are not an instruction to implement a predetermined architecture.

## End of Product Brief

Koshya is intended to become a dependable, thoughtfully designed, privacy-conscious personal finance companion. Build the right product first; choose the technology that best serves it.
