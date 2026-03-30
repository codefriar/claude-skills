---
name: typescript
description: TypeScript best practices for Salesforce Lightning Web Components (LWC). Covers type annotations, interfaces, generics, type guards, utility types, JSDoc type hints, and LWC-specific TypeScript patterns for strongly-typed component development.
---

# TypeScript Best Practices for LWC

TypeScript is the direction for frontend development. For naming conventions, documentation standards, and general LWC patterns, see the **javascript** skill.

## JSDoc Type Hints (For JavaScript Files)

Use JSDoc in JavaScript to get TypeScript-like benefits:

```javascript
/** @param {string} accountId @param {{ name: string, type: string }} options @returns {Promise<Account>} */
async function getAccount(accountId, options) {
  /* ... */
}
```

## Type Annotations

### Always Type Parameters and Returns

```typescript
function calculateTotal(items: LineItem[]): number {
  return items.reduce((sum, item) => sum + item.amount, 0);
}

async function fetchAccount(accountId: string): Promise<Account> {
  return await getAccount({ accountId });
}
```

### Type Class Properties

```typescript
export default class AccountList extends LightningElement {
  @api recordId: string;
  @track accounts: Account[] = [];
  isLoading: boolean = false;
  error: string | null = null;
  private _cache: Map<string, Account> = new Map();
}
```

### Avoid `any`—Use `unknown` and Narrow

```typescript
function handleResponse(response: unknown): void {
  if (isApiResponse(response)) {
    this.processApiResponse(response);
  }
}
```

## Interfaces and Types

```typescript
// Object shapes
interface Account {
  Id: string;
  Name: string;
  Industry?: string;
  BillingAddress?: Address;
}

// Union types
type LoadingState = "idle" | "loading" | "success" | "error";
type ApiResponse<T> = SuccessResponse<T> | ErrorResponse;

// Extension
interface Contact extends BaseRecord {
  FirstName: string;
  LastName: string;
  Email?: string;
}

// Immutability
interface Config {
  readonly apiVersion: string;
  readonly endpoints: ReadonlyArray<string>;
}
```

## Generics

```typescript
// Reusable functions
function getFieldValue<T>(record: SObject, field: string): T | undefined {
  return record[field] as T | undefined;
}

// Generic interfaces
interface ApiResult<T> {
  data: T;
  metadata: { recordCount: number; hasMore: boolean };
}

// Constrained generics
interface HasId {
  Id: string;
}
function findById<T extends HasId>(records: T[], id: string): T | undefined {
  return records.find((r) => r.Id === id);
}
```

## Type Guards

```typescript
// Type predicates
function isAccount(record: SObject): record is Account {
  return record.attributes?.type === "Account" || "Name" in record;
}

// Discriminated unions
type Action = { type: "LOAD"; payload: { recordId: string } } | { type: "SAVE"; payload: { record: Account } } | { type: "RESET" };

function reducer(state: State, action: Action): State {
  switch (action.type) {
    case "LOAD":
      return { ...state, currentId: action.payload.recordId };
    case "SAVE":
      return { ...state, record: action.payload.record };
    case "RESET":
      return initialState;
  }
}
```

## Utility Types

| Type          | Use                 | Example                                             |
| ------------- | ------------------- | --------------------------------------------------- |
| `Partial<T>`  | Optional updates    | `updateAccount(id, updates: Partial<Account>)`      |
| `Required<T>` | All props mandatory | `initializeWithDefaults(config: Required<Config>)`  |
| `Pick<T,K>`   | Select fields       | `type Summary = Pick<Account, 'Id' \| 'Name'>`      |
| `Omit<T,K>`   | Exclude fields      | `type Input = Omit<Account, 'Id' \| 'CreatedDate'>` |
| `Record<K,V>` | Key-value maps      | `type Cache = Record<string, Account>`              |
| `Readonly<T>` | Immutable           | `const config: Readonly<Config>`                    |

## LWC-Specific Patterns

### Typed Wire Handlers

```typescript
interface WireResult<T> { data?: T; error?: Error; }

@wire(getRecord, { recordId: '$recordId', fields: FIELDS })
wiredRecord({ data, error }: WireResult<RecordRepresentation>): void {
    if (data) this.accountName = getFieldValue(data, NAME_FIELD) as string;
    else if (error) this.handleError(error);
}
```

### Typed Custom Events

```typescript
interface SelectEventDetail { recordId: string; recordName: string; }

handleSelect(event: CustomEvent<SelectEventDetail>): void {
    const { recordId } = event.detail;
    this.selectedId = recordId;
}

// Dispatch with lowercase, no hyphens
this.dispatchEvent(new CustomEvent<SelectEventDetail>('select', { detail }));
```

### Typed API Properties

```typescript
export default class AccountCard extends LightningElement {
  @api recordId!: string; // Required
  @api variant: "compact" | "full" = "compact"; // Union constraint
  @api maxContacts?: number; // Optional

  private _account: Account | null = null;
  @api get account(): Account | null {
    return this._account;
  }
  set account(value: Account | null) {
    this._account = value;
  }
}
```

### Typed Component State

```typescript
interface ComponentState {
  isLoading: boolean;
  records: Account[];
  selectedId: string | null;
  error: string | null;
}

export default class AccountList extends LightningElement {
  private state: ComponentState = {
    isLoading: false,
    records: [],
    selectedId: null,
    error: null
  };
  get isLoading(): boolean {
    return this.state.isLoading;
  }
}
```

## Async/Await with Types

Always use `async/await`—never Promise chains.

```typescript
async function fetchAccounts(filters: AccountFilters): Promise<Account[]> {
  try {
    return await getAccounts({ filters });
  } catch (error) {
    throw new Error(`Failed to fetch: ${(error as Error).message}`);
  }
}

// Typed Promise.all
const [accounts, contacts]: [Account[], Contact[]] = await Promise.all([getAccounts(), getContacts()]);
```

## Error Handling

```typescript
class ApiError extends Error {
  constructor(
    message: string,
    public readonly statusCode: number
  ) {
    super(message);
    this.name = "ApiError";
  }
}

interface LdsError {
  body?: { message?: string; fieldErrors?: Record<string, Array<{ message: string }>> };
  message?: string;
}

function reduceErrors(errors: unknown): string[] {
  const arr = Array.isArray(errors) ? errors : [errors];
  return arr.reduce<string[]>((acc, error) => {
    const e = error as LdsError;
    if (typeof error === "string") acc.push(error);
    else if (e.body?.message) acc.push(e.body.message);
    else if (e.message) acc.push(e.message);
    return acc;
  }, []);
}
```

## Null Handling

```typescript
// Optional chaining + nullish coalescing
function getAccountName(account: Account | null | undefined): string {
  return account?.Name ?? "Unknown";
}

// Type guard for null check
function hasContacts(account: Account): account is Account & { Contacts: Contact[] } {
  return Array.isArray(account.Contacts) && account.Contacts.length > 0;
}
```
