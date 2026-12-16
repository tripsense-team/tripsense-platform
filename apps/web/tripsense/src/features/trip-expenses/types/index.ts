export type ParticipantKind = "MEMBER" | "GUEST";
export type ParticipantStatus = "ACTIVE" | "LEFT";
export type ParticipantAgeGroup = "ADULT" | "CHILD" | "SENIOR";

export type ExpenseCategory =
  | "FOOD"
  | "LODGING"
  | "TRANSPORT"
  | "TICKET"
  | "SHOPPING"
  | "OTHER";

export type ExpenseVisibility = "GROUP" | "PERSONAL";
export type ExpenseSplitMethod = "SHARES" | "EXACT" | "ITEMIZED";
export type ExpenseItemKind = "ITEM" | "FEE" | "DISCOUNT";

export type SettlementStatus =
  | "PENDING_CONFIRMATION"
  | "CONFIRMED"
  | "REJECTED"
  | "CANCELLED";

export type SettlementAlgorithm = "EXACT_DP" | "GREEDY";

export interface ExpenseParticipantDto {
  id: string;
  kind: ParticipantKind;
  userId: string | null;
  displayName: string | null;
  ageGroup: ParticipantAgeGroup | null;
  defaultWeight: string;
  settleViaParticipantId: string | null;
  managedByUserId: string | null;
  status: ParticipantStatus;
  sortOrder: number;
}

export interface HouseholdBalanceDto {
  representativeParticipantId: string;
  memberParticipantIds: string[];
  paidMinor: number;
  owedMinor: number;
  sentConfirmedMinor: number;
  receivedConfirmedMinor: number;
  pendingNetMinor: number;
  netExactMinor: number;
  netRoundedMinor: number;
  roundingDeltaMinor: number;
}

export interface SuggestedTransferDto {
  fromParticipantId: string;
  toParticipantId: string;
  amountMinor: number;
}

export interface SettlementPlanDto {
  algorithm: SettlementAlgorithm;
  transfers: SuggestedTransferDto[];
}

export interface SettlementDto {
  id: string;
  fromParticipantId: string;
  toParticipantId: string;
  amountMinor: number;
  status: SettlementStatus;
  note: string | null;
  recordedByUserId: string;
  resolvedByUserId: string | null;
  resolvedAt: string | null;
  version: number;
  createdAt: string;
}

export interface MyLedgerSummaryDto {
  participantId: string;
  representativeParticipantId: string;
  householdNetRoundedMinor: number;
  householdNetExactMinor: number;
  isOwner: boolean;
}

export interface ExpenseLedgerOverviewDto {
  revision: number;
  currency: string;
  currencyScale: number;
  transferRoundingMinor: number;
  editable: boolean;
  totalGroupSpentMinor: number;
  participants: ExpenseParticipantDto[];
  households: HouseholdBalanceDto[];
  plan: SettlementPlanDto;
  settlements: SettlementDto[];
  me: MyLedgerSummaryDto;
  budget?: BudgetSummary;
  ledgerState?: "OPEN" | "FINALIZED" | "SETTLED";
  currentFinalization?: FinalizationSummary | null;
  generalCommentCount?: number;
}

export interface ExplanationLineDto {
  label: string;
  weight: string | null;
  totalWeight: string | null;
  amountMinor: number;
}

export interface ExpenseItemShareDto {
  participantId: string;
  weight: string;
  itemShareMinor: number;
}

export interface ExpenseItemDto {
  id: string | null;
  kind: ExpenseItemKind;
  label: string;
  amountMinor: number;
  sortOrder: number;
  shares: ExpenseItemShareDto[];
}

export interface ExpenseShareDto {
  participantId: string;
  weight: string | null;
  shareMinor: number;
  roundingAdjustmentMinor: number;
  explanation: ExplanationLineDto[];
}

export interface ExpenseDto {
  id: string | null;
  version: number | null;
  title: string;
  category: ExpenseCategory;
  amountMinor: number;
  currency: string;
  spentAt: string;
  visibility: ExpenseVisibility;
  splitMethod: ExpenseSplitMethod;
  payerParticipantId: string;
  createdByUserId: string;
  note: string | null;
  shares: ExpenseShareDto[];
  items: ExpenseItemDto[];
  createdAt: string;
  updatedAt: string;
  budgetImpact?: BudgetImpact | null;
  commentCount?: number;
}

export interface ExpensePageDto {
  items: ExpenseDto[];
  nextCursor: string | null;
}

export interface StatementExpenseLineDto {
  expenseId: string;
  title: string;
  category: ExpenseCategory;
  spentAt: string;
  totalExpenseMinor: number;
  payerParticipantId: string;
  householdPaidMinor: number;
  householdOwedMinor: number;
  householdDeltaMinor: number;
  memberExplanations: ExplanationLineDto[];
}

export interface HouseholdStatementDto {
  representativeParticipantId: string;
  householdMembers: ExpenseParticipantDto[];
  currency: string;
  transferRoundingMinor: number;
  paidMinor: number;
  owedMinor: number;
  sentConfirmedMinor: number;
  receivedConfirmedMinor: number;
  netExactMinor: number;
  netRoundedMinor: number;
  roundingDeltaMinor: number;
  expenses: StatementExpenseLineDto[];
  settlements: SettlementDto[];
}

// --- Request Payloads ---

export interface CreateParticipantPayload {
  displayName: string;
  ageGroup?: ParticipantAgeGroup | null;
  defaultWeight?: number | string | null;
  settleViaParticipantId?: string | null;
}

export interface UpdateParticipantPayload {
  displayName?: string;
  ageGroup?: ParticipantAgeGroup | null;
  defaultWeight?: number | string | null;
  settleViaParticipantId?: string | null;
  clearSettleVia?: boolean;
}

export interface ShareInputPayload {
  participantId: string;
  weight?: number | string | null;
  amountMinor?: number | null;
}

export interface ItemInputPayload {
  kind: ExpenseItemKind;
  label: string;
  amountMinor: number;
  shares?: ShareInputPayload[];
}

export interface UpsertExpensePayload {
  clientRequestId?: string;
  version?: number | null;
  title: string;
  category: ExpenseCategory;
  amountMinor: number;
  spentAt?: string;
  visibility: ExpenseVisibility;
  payerParticipantId: string;
  splitMethod: ExpenseSplitMethod;
  shares?: ShareInputPayload[];
  items?: ItemInputPayload[];
  note?: string | null;
}

export interface CreateSettlementPayload {
  clientRequestId: string;
  fromParticipantId: string;
  toParticipantId: string;
  amountMinor: number;
  note?: string | null;
}

export interface TripExpenseRealtimeEvent {
  eventId: string;
  type: "EXPENSE_LEDGER_CHANGED";
  tripId: string;
  ledgerRevision: number;
  actorUserId: string;
}

export interface BudgetSummary {
  currency: string;
  budgetMinor: number | null;
  spentMinor: number;
  remainingMinor: number | null;
  overrunMinor: number | null;
  usedBasisPoints: string | null;
  status: "UNSET" | "NORMAL" | "NEAR_LIMIT" | "AT_LIMIT" | "OVER_BUDGET" | "CURRENCY_MISMATCH";
}
export interface BudgetImpact { current: BudgetSummary; projected: BudgetSummary; ledgerRevision: number }
export interface ExpenseComment {
  id: string; expenseId: string | null;
  author: { userId: string; displayName: string; avatarUrl: string | null };
  content: string | null; version: number; deleted: boolean;
  createdAt: string; editedAt: string | null; canEdit: boolean; canDelete: boolean;
}
export interface CommentPage { items: ExpenseComment[]; nextCursor: string | null }
export interface FinalizationSummary {
  id: string; revision: number; createdAt: string; createdByUserId: string; isCurrent: boolean;
}
export interface FinalizationDto extends FinalizationSummary {
  tripId: string; budget: BudgetSummary; totalGroupSpentMinor: number; currency: string;
  currencyScale: number; transferRoundingMinor: number; households: HouseholdBalanceDto[]; plan: SettlementPlanDto;
}
export interface FinalizationPage { items: FinalizationSummary[]; nextCursor: string | null }
export interface ExpenseCommentEvent {
  eventId: string; type: "COMMENT_CHANGED"; tripId: string; expenseId: string | null;
  commentId: string; action: "CREATED" | "UPDATED" | "DELETED"; occurredAt: string;
}
