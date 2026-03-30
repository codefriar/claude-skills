---
name: javascript
description: Modern JavaScript best practices for Salesforce Lightning Web Components (LWC). Covers ES6+ features, async/await patterns, module syntax, naming conventions, documentation standards, ESLint, error handling, modularity, and LWC-specific JavaScript patterns.
---

# JavaScript Best Practices for LWC

## ESLint

Run via `npm run lint` (with `--fix` for auto-fix). Fix all errors before committing—CI will fail otherwise.

**Key rules:** No unused variables (prefix intentionally unused with `_`), no console.log in production, LWC-specific rules via `@salesforce/eslint-config-lwc`.

## Documentation Standards

**File header (required):**

```javascript
/** @file contractCard.js @description Displays contract details with renewal actions */
```

**Public methods (required):**

```javascript
/**
 * Fetches account details and populates component state.
 * @param {string} accountId - 18-character Salesforce Account ID
 * @returns {Promise<void>}
 * @throws {Error} When account not found or user lacks access
 */
async loadAccount(accountId) { /* ... */ }
```

## Modern JavaScript Patterns

### async/await (Required)

Always use `async/await` for asynchronous operations—never Promise chains or callbacks.

```javascript
async handleSave() {
    try {
        this.isLoading = true;
        const account = await getAccountById({ accountId: this.recordId });
        await updateAccount({ account: this.modifiedAccount });
        this.showToast('Success', 'Account updated', 'success');
    } catch (error) {
        this.showToast('Error', error.body?.message || error.message, 'error');
    } finally {
        this.isLoading = false;
    }
}
```

### ES6+ Requirements

- Use `const`/`let`, never `var`
- Use arrow functions for callbacks: `items.forEach(item => this.process(item))`
- Use template literals: `` `Hello, ${name}` ``
- Use destructuring: `const { accountId, name } = this.recordData`
- Use spread operator: `const updated = { ...record, status: 'Active' }`
- Use optional chaining and nullish coalescing: `const city = account?.BillingAddress?.City ?? 'Unknown'`

### Array Methods Over Loops

```javascript
const names = accounts.map((a) => a.Name);
const active = contacts.filter((c) => c.IsActive);
const primary = contacts.find((c) => c.IsPrimary);
const hasErrors = results.some((r) => r.hasError);
const total = items.reduce((sum, item) => sum + item.amount, 0);
```

## Naming Conventions

| Element           | Convention               | Example                            |
| ----------------- | ------------------------ | ---------------------------------- |
| Files             | camelCase                | `contractCard.js`                  |
| Classes           | PascalCase               | `ContractCard`                     |
| Methods/Variables | camelCase                | `handleSaveClick`, `accountList`   |
| Constants         | UPPER_SNAKE              | `MAX_RECORDS`                      |
| Private fields    | \_camelCase              | `_internalState`                   |
| Booleans          | is/has/can/should prefix | `isLoading`, `hasError`            |
| Event handlers    | handle prefix            | `handleClick`, `handleInputChange` |

## Size Guidelines

| Element         | Limit       | Action if Exceeded                   |
| --------------- | ----------- | ------------------------------------ |
| Component JS    | < 300 lines | Extract utilities, split component   |
| Function/method | < 30 lines  | Extract helper functions             |
| Parameters      | < 4         | Use options object                   |
| Nesting depth   | < 3 levels  | Use early returns, extract functions |

## LWC-Specific Patterns

### Custom Events

Use lowercase, no hyphens:

```javascript
this.dispatchEvent(
  new CustomEvent("recordselect", {
    detail: { id: selectedId, timestamp: Date.now() },
    bubbles: true,
    composed: true
  })
);
```

### Reactivity

```javascript
export default class MyComponent extends LightningElement {
  count = 0; // Primitives reactive by default
  @track config = { theme: "light" }; // @track for object mutations
  items = [];

  addItem(item) {
    this.items = [...this.items, item]; // Reassignment is reactive
  }
}
```

### Wire Decorators

```javascript
@wire(getRecord, { recordId: '$recordId', fields: FIELDS })
wiredRecord({ error, data }) {
    if (data) this.processRecord(data);
    else if (error) this.handleError(error);
}
```

### Getters for Computed Values

```javascript
get isDisabled() { return this.isLoading || !this.isValid; }
get hasRecords() { return this.records?.length > 0; }
```

## Modularity and Code Sharing

### Component File Structure

```
contractCard/
├── contractCard.js           # Main component
├── contractCardHelper.js     # Helper functions
├── constants.js              # Constants
└── contractCard.html
```

### Library LWC Pattern

Create utility components with no UI:

```javascript
// utils/utils.js - re-exports from sibling files
export { formatDate, parseDate } from "./dateUtils";
export { formatCurrency } from "./currencyUtils";

// Usage in other components
import { formatCurrency, formatDate } from "c/utils";
```

## Module Import Order

```javascript
// 1. LWC framework
import { LightningElement, api, wire, track } from "lwc";
// 2. Lightning platform
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getRecord } from "lightning/uiRecordApi";
// 3. Apex
import getAccounts from "@salesforce/apex/AccountController.getAccounts";
// 4. Schema
import ACCOUNT_OBJECT from "@salesforce/schema/Account";
// 5. Static resources, labels
import LOGO from "@salesforce/resourceUrl/companyLogo";
// 6. Library components
import { formatCurrency } from "c/utils";
```

## Error Handling

```javascript
reduceErrors(errors) {
    if (!Array.isArray(errors)) errors = [errors];
    return errors.filter(e => !!e).map(error => {
        if (typeof error === 'string') return error;
        if (error.body?.message) return error.body.message;
        if (error.body?.fieldErrors) {
            return Object.values(error.body.fieldErrors).flat().map(fe => fe.message).join(', ');
        }
        return error.message || error.statusText || 'Unknown error';
    }).join(', ');
}
```

## Performance

**Debounce input handlers:**

```javascript
handleSearchInput(event) {
    clearTimeout(this._debounceTimer);
    this._debounceTimer = setTimeout(() => {
        this.searchTerm = event.target.value;
    }, 300);
}
```

**Use private fields for non-reactive state:** `_internalCounter = 0`
