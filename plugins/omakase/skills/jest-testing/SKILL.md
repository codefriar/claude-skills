---
name: jest-testing
description: Jest testing best practices for Salesforce Lightning Web Components (LWC). Covers AAA pattern, required logical path coverage, async testing with async/await, mocking wire adapters, mocking Apex, DOM querying, event testing, and LWC-specific Jest patterns using sfdx-lwc-jest.
---

# Jest Testing Best Practices for LWC

Run tests via `npm run test:unit`, `npm run test:unit:coverage`, or `npm run test:unit -- --watch`. See `package.json` for all scripts.

## Test File Structure

```
myComponent/
├── myComponent.js
└── __tests__/
    └── myComponent.test.js
```

```javascript
/** @file myComponent.test.js @description Jest tests for myComponent LWC */
import { createElement } from "lwc";
import MyComponent from "c/myComponent";

describe("c-my-component", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("renders component successfully", async () => {
    const element = createElement("c-my-component", { is: MyComponent });
    document.body.appendChild(element);
    await Promise.resolve();
    expect(element).not.toBeNull();
  });
});
```

## Arrange-Act-Assert (AAA) Pattern

```javascript
it("displays contract name when data is loaded", async () => {
  // Arrange
  getContract.mockResolvedValue({ Id: "800xx0000001", Name: "Test Contract" });
  const element = createElement("c-contract-card", { is: ContractCard });
  element.recordId = "800xx0000001";

  // Act
  document.body.appendChild(element);
  await Promise.resolve();

  // Assert
  expect(element.shadowRoot.querySelector(".contract-name").textContent).toBe("Test Contract");
});
```

## Required Logical Path Coverage

Every test suite must cover:

| Path                  | Example                           |
| --------------------- | --------------------------------- |
| Happy path            | Data loads successfully           |
| Error handling        | API call fails                    |
| Empty state           | No records returned               |
| Loading state         | Spinner shown while fetching      |
| Conditional rendering | Different UI based on record type |
| User interactions     | Button clicks, form submissions   |
| Edge cases            | Null values, boundary conditions  |

```javascript
// Error handling
it("displays error when load fails", async () => {
  getContract.mockRejectedValue(new Error("Network error"));
  const element = createElement("c-contract-card", { is: ContractCard });
  element.recordId = "800xx0000001";
  document.body.appendChild(element);
  await Promise.resolve();
  expect(element.shadowRoot.querySelector(".error-message")).not.toBeNull();
});

// Loading state
it("displays spinner while fetching", async () => {
  getContract.mockImplementation(() => new Promise(() => {})); // Never resolves
  const element = createElement("c-contract-card", { is: ContractCard });
  element.recordId = "800xx0000001";
  document.body.appendChild(element);
  await Promise.resolve();
  expect(element.shadowRoot.querySelector("lightning-spinner")).not.toBeNull();
});
```

## Async Testing

Always use `async/await`—never callbacks or Promise chains.

```javascript
it("updates DOM after state change", async () => {
  const element = createElement("c-counter", { is: Counter });
  document.body.appendChild(element);
  await Promise.resolve();

  element.shadowRoot.querySelector("button").click();
  await Promise.resolve(); // Wait for DOM update

  expect(element.shadowRoot.querySelector(".count").textContent).toBe("1");
});
```

For multiple async operations, chain awaits: `await Promise.resolve(); await Promise.resolve();`

## Mocking Apex Methods

```javascript
import getContract from "@salesforce/apex/ContractController.getContract";

jest.mock("@salesforce/apex/ContractController.getContract", () => ({ default: jest.fn() }), { virtual: true });

// In tests:
getContract.mockResolvedValue(mockData); // Success
getContract.mockRejectedValue(new Error()); // Error
```

### Verifying Apex Calls

```javascript
it("calls saveAccount with correct params", async () => {
  saveAccount.mockResolvedValue({ Id: "001xx", Name: "New Account" });
  const element = createElement("c-account-form", { is: AccountForm });
  document.body.appendChild(element);
  await Promise.resolve();

  const input = element.shadowRoot.querySelector('[data-id="name-input"]');
  input.value = "New Account";
  input.dispatchEvent(new CustomEvent("change"));
  await Promise.resolve();

  element.shadowRoot.querySelector('[data-id="save-button"]').click();
  await Promise.resolve();

  expect(saveAccount).toHaveBeenCalledWith({ record: { Name: "New Account" } });
});
```

## Mocking Wire Adapters

```javascript
import { registerLdsTestWireAdapter } from "@salesforce/sfdx-lwc-jest";
import { getRecord } from "lightning/uiRecordApi";

const getRecordAdapter = registerLdsTestWireAdapter(getRecord);

it("displays account name from wire", async () => {
  const element = createElement("c-account-card", { is: AccountCard });
  document.body.appendChild(element);

  getRecordAdapter.emit({ fields: { Name: { value: "Acme Corp" } } });
  await Promise.resolve();

  expect(element.shadowRoot.querySelector(".account-name").textContent).toBe("Acme Corp");
});

it("handles wire error", async () => {
  const element = createElement("c-account-card", { is: AccountCard });
  document.body.appendChild(element);

  getRecordAdapter.error();
  await Promise.resolve();

  expect(element.shadowRoot.querySelector(".error")).not.toBeNull();
});
```

## DOM Querying

```javascript
// Prefer data-id for stability
const btn = element.shadowRoot.querySelector('[data-id="submit-btn"]');

// Component names work too
const button = element.shadowRoot.querySelector("lightning-button");

// Multiple elements
const rows = element.shadowRoot.querySelectorAll("tr.data-row");
expect(rows).toHaveLength(5);
```

Avoid fragile structural queries like `div > div > button`.

## Event Testing

### Dispatching Events

```javascript
it("dispatches select event when clicked", async () => {
  const element = createElement("c-account-list", { is: AccountList });
  element.accounts = [{ Id: "001xx", Name: "Test Account" }];
  document.body.appendChild(element);
  await Promise.resolve();

  const handler = jest.fn();
  element.addEventListener("select", handler);

  element.shadowRoot.querySelector('[data-id="account-item"]').click();
  await Promise.resolve();

  expect(handler).toHaveBeenCalledTimes(1);
  expect(handler.mock.calls[0][0].detail).toEqual({ recordId: "001xx", recordName: "Test Account" });
});
```

### Simulating Input Events

```javascript
const input = element.shadowRoot.querySelector("lightning-input");
input.value = "search term";
input.dispatchEvent(new CustomEvent("change", { detail: { value: "search term" } }));
await Promise.resolve();
```

## Mocking Navigation

```javascript
const mockNavigateCalls = [];

jest.mock(
  "lightning/navigation",
  () => {
    const Navigate = Symbol.for("lightning.NavigationMixin.Navigate");
    const GenerateUrl = Symbol.for("lightning.NavigationMixin.GenerateUrl");
    return {
      NavigationMixin: (Base) =>
        class extends Base {
          [Navigate](pageRef) {
            mockNavigateCalls.push(pageRef);
          }
          [GenerateUrl](_pageRef) {
            return Promise.resolve("/mock-url");
          }
        },
      Navigate,
      GenerateUrl
    };
  },
  { virtual: true }
);

// In afterEach: mockNavigateCalls.length = 0;

it("navigates to record page", async () => {
  // ... setup and click
  expect(mockNavigateCalls[0]).toEqual({
    type: "standard__recordPage",
    attributes: { recordId: "001xx000003ABCDEFG", actionName: "view" }
  });
});
```

## Common Assertions

```javascript
// Equality
expect(value).toBe(expected); // Strict ===
expect(value).toEqual(expected); // Deep equality

// Truthiness
expect(value).toBeTruthy();
expect(value).toBeNull();
expect(value).toBeDefined();

// DOM
expect(element).not.toBeNull();
expect(element.textContent).toContain("text");

// Arrays
expect(array).toHaveLength(3);
expect(array).toContain(item);

// Mocks
expect(mockFn).toHaveBeenCalled();
expect(mockFn).toHaveBeenCalledWith(expectedArg);
expect(mockFn).toHaveBeenCalledTimes(2);
```

## Test Organization

```javascript
describe("c-account-form", () => {
  // Helper to create component
  function createComponent(props = {}) {
    const element = createElement("c-account-form", { is: AccountForm });
    Object.assign(element, { recordId: "001xx", mode: "view", ...props });
    return element;
  }

  describe("rendering", () => {
    /* tests */
  });
  describe("validation", () => {
    /* tests */
  });
  describe("form submission", () => {
    /* tests */
  });
});
```

**Use descriptive test names:** "displays error message when API call fails" not "works correctly"
