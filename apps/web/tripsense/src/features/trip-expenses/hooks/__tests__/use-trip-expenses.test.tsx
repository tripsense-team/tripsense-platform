import * as React from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { expect, it, vi } from "vitest";
import { useTripExpenses } from "../use-trip-expenses";

const api = vi.hoisted(() => ({getOverview:vi.fn(),listExpenses:vi.fn(),createSettlement:vi.fn()}));
vi.mock("../../services/trip-expenses-api",()=>({tripExpensesApi:api}));

it("retains the settlement idempotency key after uncertain failure and clears it after success",async()=>{
  (globalThis as {IS_REACT_ACT_ENVIRONMENT?:boolean}).IS_REACT_ACT_ENVIRONMENT=true;
  api.getOverview.mockResolvedValue(null);api.listExpenses.mockResolvedValue({items:[]});
  api.createSettlement.mockRejectedValueOnce(new Error("timeout")).mockResolvedValue({id:"settlement"});
  let hook:ReturnType<typeof useTripExpenses>;
  function Harness(){hook=useTripExpenses("trip");return null;}
  const container=document.createElement("div");document.body.appendChild(container);const root=createRoot(container);
  const client=new QueryClient({defaultOptions:{queries:{retry:false},mutations:{retry:false}}});
  try {
    await act(async()=>root.render(<QueryClientProvider client={client}><Harness /></QueryClientProvider>));
    const body={fromParticipantId:"from",toParticipantId:"to",amountMinor:110000};
    await act(async()=>{await expect(hook!.createSettlement({...body,clientRequestId:"first"})).rejects.toThrow("timeout");});
    await act(async()=>{await hook!.createSettlement({...body,clientRequestId:"retry"});});
    expect(api.createSettlement.mock.calls[1][1].clientRequestId).toBe("first");
    await act(async()=>{await hook!.createSettlement({...body,clientRequestId:"new-payment"});});
    expect(api.createSettlement.mock.calls[2][1].clientRequestId).toBe("new-payment");
  } finally {await act(async()=>root.unmount());client.clear();container.remove();}
});

it("loads expenses beyond the first 100 and preserves the visible page when loading more fails",async()=>{
  vi.clearAllMocks();
  (globalThis as {IS_REACT_ACT_ENVIRONMENT?:boolean}).IS_REACT_ACT_ENVIRONMENT=true;
  api.getOverview.mockResolvedValue(null);
  const firstPage=Array.from({length:100},(_,index)=>({id:`expense-${index}`}));
  let attempts=0;
  api.listExpenses.mockImplementation((_tripId,params)=>{
    if(!params.cursor)return Promise.resolve({items:firstPage,nextCursor:"100"});
    if(attempts++===0)return Promise.reject(new Error("Connection lost"));
    return Promise.resolve({items:[{id:"expense-100"}],nextCursor:null});
  });
  let hook:ReturnType<typeof useTripExpenses>;
  function Harness(){hook=useTripExpenses("pagination-trip");return null;}
  const container=document.createElement("div");document.body.appendChild(container);const root=createRoot(container);
  const client=new QueryClient({defaultOptions:{queries:{retry:false}}});
  try {
    await act(async()=>root.render(<QueryClientProvider client={client}><Harness /></QueryClientProvider>));
    await act(async()=>{await new Promise(r=>setTimeout(r,20));});
    expect(hook!.expenses).toHaveLength(100);expect(hook!.hasMoreExpenses).toBe(true);
    await act(async()=>{await hook!.loadMoreExpenses();});
    await act(async()=>{await new Promise(r=>setTimeout(r,20));});
    expect(hook!.expenses).toHaveLength(100);expect(hook!.error).toBeNull();
    expect(hook!.loadMoreExpensesError?.message).toBe("Connection lost");
    await act(async()=>{await hook!.loadMoreExpenses();});
    await act(async()=>{await new Promise(r=>setTimeout(r,20));});
    expect(hook!.expenses).toHaveLength(101);expect(hook!.expenses.at(-1)?.id).toBe("expense-100");
    expect(hook!.hasMoreExpenses).toBe(false);expect(hook!.loadMoreExpensesError).toBeNull();
    expect(api.listExpenses).toHaveBeenLastCalledWith("pagination-trip",{limit:100,cursor:"100"});
  } finally {await act(async()=>root.unmount());client.clear();container.remove();}
});
