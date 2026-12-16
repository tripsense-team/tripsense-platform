import * as React from "react";
import { act } from "react";
import { createRoot, type Root } from "react-dom/client";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { beforeEach, afterEach, describe, expect, it, vi } from "vitest";
import { I18nProvider } from "@/i18n";
import { ExpenseBudgetCard } from "../expense-budget-card";
import { ExpenseCommentThread } from "../expense-comment-thread";
import { ExpenseLedgerLifecycle } from "../expense-ledger-lifecycle";
import type { ExpenseLedgerOverviewDto, ExpenseParticipantDto, HouseholdBalanceDto } from "../../types";
import { ExpenseSplitSummary } from "../expense-split-summary";

const api = vi.hoisted(() => ({comments:vi.fn(),createComment:vi.fn(),finalize:vi.fn(),finalizations:vi.fn(),finalization:vi.fn()}));
vi.mock("../../services/trip-expenses-api",()=>({tripExpensesApi:api}));

describe("expense budget, discussion and finalization",()=>{
  let container: HTMLDivElement; let root: Root;
  beforeEach(()=>{
    (globalThis as {IS_REACT_ACT_ENVIRONMENT?:boolean}).IS_REACT_ACT_ENVIRONMENT=true;
    container=document.createElement("div");document.body.appendChild(container);root=createRoot(container);
    api.comments.mockResolvedValue({items:[],nextCursor:null});
    api.finalize.mockResolvedValue({id:"report-1"});
    api.finalizations.mockResolvedValue({items:[],nextCursor:null});
  });
  afterEach(async()=>{await act(async()=>root.unmount());container.remove();vi.clearAllMocks();});
  async function render(element:React.ReactNode){
    const client=new QueryClient({defaultOptions:{queries:{retry:false},mutations:{retry:false}}});
    await act(async()=>{root.render(<QueryClientProvider client={client}><I18nProvider initialLocale="vi">{element}</I18nProvider></QueryClientProvider>);});
    await act(async()=>{await new Promise(r=>setTimeout(r,20));});
  }
  it("shows the exact budget overrun while capping only the progress bar",async()=>{
    await render(<ExpenseBudgetCard currencyScale={0} budget={{currency:"VND",budgetMinor:3_000_000,spentMinor:3_110_000,remainingMinor:-110_000,overrunMinor:110_000,usedBasisPoints:"10366",status:"OVER_BUDGET"}} />);
    expect(container.textContent).toContain("110.000");
    expect(container.textContent).toContain("103,66%");
    expect(container.textContent).not.toContain("{{amount}}");
    expect(container.querySelector('[role="progressbar"]')?.getAttribute("aria-valuenow")).toBe("100");
  });
  it("renders comments as literal text without injecting HTML",async()=>{
    api.comments.mockResolvedValue({items:[{id:"c",expenseId:null,author:{userId:"u",displayName:"An",avatarUrl:null},content:"<script>unsafe()</script>",version:0,deleted:false,createdAt:"2026-12-13T12:00:00Z",editedAt:null,canEdit:false,canDelete:false}],nextCursor:null});
    await render(<ExpenseCommentThread tripId="trip" defaultOpen readOnly />);
    expect(container.textContent).toContain("<script>unsafe()</script>");
    expect(container.querySelector("script")).toBeNull();
    expect(container.querySelector("textarea")).toBeNull();
  });
  it("requires owner confirmation and blocks finalization while payments await confirmation",async()=>{
    const overview:ExpenseLedgerOverviewDto={revision:2,currency:"VND",currencyScale:0,transferRoundingMinor:1000,editable:true,totalGroupSpentMinor:110000,participants:[],households:[],plan:{algorithm:"EXACT_DP",transfers:[]},settlements:[{id:"s",fromParticipantId:"a",toParticipantId:"b",amountMinor:55000,status:"PENDING_CONFIRMATION",note:null,recordedByUserId:"u",resolvedByUserId:null,resolvedAt:null,version:0,createdAt:"2026-12-13T12:00:00Z"}],me:{participantId:"p",representativeParticipantId:"p",householdNetRoundedMinor:0,householdNetExactMinor:0,isOwner:true},ledgerState:"OPEN"};
    await render(<ExpenseLedgerLifecycle tripId="trip" overview={overview} archived={false} resolveName={()=>"An"} onFinalized={vi.fn()} />);
    const trigger=[...container.querySelectorAll("button")].find(b=>b.textContent?.includes("Chốt chi tiêu"))!;
    await act(async()=>trigger.click());
    const dialog=document.querySelector('[role="dialog"]')!;
    expect(dialog.textContent).toContain("Còn giao dịch chờ xác nhận");
    const confirm=[...dialog.querySelectorAll("button")].find(b=>b.textContent==="Xác nhận")!;
    expect(confirm.disabled).toBe(true);expect(api.finalize).not.toHaveBeenCalled();
  });

  function participant(id: string): ExpenseParticipantDto {
    return {id,kind:"MEMBER",userId:id,displayName:id,ageGroup:null,defaultWeight:"1",settleViaParticipantId:null,managedByUserId:null,status:"ACTIVE",sortOrder:0};
  }
  function household(id: string, paid: number, owed: number): HouseholdBalanceDto {
    return {representativeParticipantId:id,memberParticipantIds:[id],paidMinor:paid,owedMinor:owed,sentConfirmedMinor:0,receivedConfirmedMinor:0,pendingNetMinor:0,netExactMinor:paid-owed,netRoundedMinor:paid-owed,roundingDeltaMinor:0};
  }
  it("shows each share even when a single participant needs no transfer",async()=>{
    await render(<ExpenseSplitSummary households={[household("An",110000,110000)]} participants={[participant("An")]} currency="VND" currencyScale={0} resolveName={p=>p?.displayName ?? "?"} />);
    expect(container.textContent).toContain("chỉ có 1 người");
    expect(container.textContent).toContain("Chia cho");
    const row=container.querySelector("article")!;
    expect(row.textContent).toContain("An");
    expect(row.textContent).toContain("110.000");
    expect(row.textContent).toContain("Không còn phải chuyển");
  });
  it("shows different paid and owed amounts for a three-person split",async()=>{
    await render(<ExpenseSplitSummary households={[household("An",300000,100000),household("Bình",0,100000),household("Chi",0,100000)]} participants={[participant("An"),participant("Bình"),participant("Chi")]} currency="VND" currencyScale={0} resolveName={p=>p?.displayName ?? "?"} />);
    const rows=[...container.querySelectorAll("article")];
    expect(rows).toHaveLength(3);
    expect(rows[0].textContent).toContain("200.000");
    expect(rows[0].textContent).toContain("Còn được nhận");
    expect(rows[1].textContent).toContain("100.000");
    expect(rows[1].textContent).toContain("Còn phải trả");
    expect(container.querySelector('[role="note"]')).toBeNull();
  });
  it("distinguishes grouped companions from independently settling members",async()=>{
    const grouped=household("An",300000,300000);grouped.memberParticipantIds=["An","Bình","Chi"];
    await render(<ExpenseSplitSummary households={[grouped]} participants={[participant("An"),participant("Bình"),participant("Chi")]} currency="VND" currencyScale={0} resolveName={p=>p?.displayName ?? "?"} />);
    expect(container.textContent).toContain("gộp thanh toán qua cùng một người");
    expect(container.textContent).toContain("Bình, Chi");
    expect(container.querySelector('[role="note"]')).toBeNull();
  });
  it("opens the saved split report after finalization and preserves its historical amounts",async()=>{
    const participants=[participant("An"),participant("Bình"),participant("Chi")];
    const households=[household("An",300000,100000),household("Bình",0,100000),household("Chi",0,100000)];
    const budget={currency:"VND",budgetMinor:500000,spentMinor:300000,remainingMinor:200000,overrunMinor:0,usedBasisPoints:"6000",status:"NORMAL" as const};
    const overview:ExpenseLedgerOverviewDto={revision:3,currency:"VND",currencyScale:0,transferRoundingMinor:1000,editable:true,totalGroupSpentMinor:300000,participants,households,plan:{algorithm:"EXACT_DP",transfers:[{fromParticipantId:"Bình",toParticipantId:"An",amountMinor:100000},{fromParticipantId:"Chi",toParticipantId:"An",amountMinor:100000}]},settlements:[],me:{participantId:"An",representativeParticipantId:"An",householdNetRoundedMinor:200000,householdNetExactMinor:200000,isOwner:true},ledgerState:"OPEN",budget};
    api.finalization.mockResolvedValue({id:"report-1",tripId:"trip",revision:4,createdAt:"2026-12-13T12:00:00Z",createdByUserId:"An",isCurrent:true,budget,totalGroupSpentMinor:300000,currency:"VND",currencyScale:0,transferRoundingMinor:1000,households,plan:overview.plan});
    api.finalizations.mockResolvedValue({items:[{id:"report-1",revision:4,createdAt:"2026-12-13T12:00:00Z",createdByUserId:"An",isCurrent:true}],nextCursor:null});
    const onFinalized=vi.fn();
    await render(<ExpenseLedgerLifecycle tripId="trip" overview={overview} archived={false} resolveName={p=>p?.displayName ?? "?"} onFinalized={onFinalized} />);
    await act(async()=>[...container.querySelectorAll("button")].find(b=>b.textContent?.includes("Chốt chi tiêu"))!.click());
    await act(async()=>[...document.querySelector('[role="dialog"]')!.querySelectorAll("button")].find(b=>b.textContent==="Xác nhận")!.click());
    await act(async()=>{await new Promise(r=>setTimeout(r,40));});
    expect(onFinalized).toHaveBeenCalledOnce();
    const dialog=document.querySelector('[role="dialog"]')!;
    expect(dialog.textContent).toContain("Báo cáo chốt sổ");
    expect(dialog.querySelectorAll("article")).toHaveLength(3);
    expect(dialog.textContent).toContain("200.000");
    expect(api.finalization).toHaveBeenCalledWith("trip","report-1");
  });
});
