import { afterEach, describe, expect, it, vi } from "vitest";
import { shareVisibleStream } from "../shared-visible-stream";

afterEach(() => { Object.defineProperty(document, "visibilityState", { configurable: true, value: "visible" }); });

describe("shared visible streams", () => {
  it("uses one transport for two subscribers and aborts it only when the last leaves", async () => {
    let emit: (n: number) => void = () => {};
    let transportSignal: AbortSignal;
    const run = vi.fn((signal: AbortSignal, receive: (n: number) => void) => {
      transportSignal = signal; emit = receive;
      return new Promise<void>(resolve => signal.addEventListener("abort", () => resolve()));
    });
    const a = new AbortController(), b = new AbortController();
    const onA = vi.fn(), onB = vi.fn();
    const first = shareVisibleStream({key:"test:shared",signal:a.signal,run,receive:onA});
    const second = shareVisibleStream({key:"test:shared",signal:b.signal,run,receive:onB});
    expect(run).toHaveBeenCalledTimes(1);
    emit(1); expect(onA).toHaveBeenCalledWith(1); expect(onB).toHaveBeenCalledWith(1);
    a.abort(); await first; expect(transportSignal!.aborted).toBe(false);
    emit(2); expect(onA).toHaveBeenCalledTimes(1); expect(onB).toHaveBeenCalledTimes(2);
    b.abort(); await second; expect(transportSignal!.aborted).toBe(true);
  });

  it("releases hidden-tab connections and resumes with reconciliation", async () => {
    const signals: AbortSignal[] = [];
    const run = vi.fn((signal: AbortSignal) => {
      signals.push(signal);
      return new Promise<void>(resolve => signal.addEventListener("abort", () => resolve()));
    });
    const caller = new AbortController(); const resume = vi.fn();
    const promise = shareVisibleStream({key:"test:visibility",signal:caller.signal,run,receive:vi.fn(),resume});
    expect(run).toHaveBeenCalledTimes(1);
    Object.defineProperty(document,"visibilityState",{configurable:true,value:"hidden"});
    document.dispatchEvent(new Event("visibilitychange"));
    expect(signals[0].aborted).toBe(true);
    Object.defineProperty(document,"visibilityState",{configurable:true,value:"visible"});
    document.dispatchEvent(new Event("visibilitychange"));
    expect(resume).toHaveBeenCalledTimes(1); expect(run).toHaveBeenCalledTimes(2);
    caller.abort(); await promise;
  });

  it("does not share authenticated scopes or open a transport in a background tab", async () => {
    Object.defineProperty(document,"visibilityState",{configurable:true,value:"hidden"});
    const run = vi.fn((signal: AbortSignal) => new Promise<void>(resolve => signal.addEventListener("abort",()=>resolve())));
    const a=new AbortController(),b=new AbortController();
    const p=shareVisibleStream({key:"user:a",signal:a.signal,run,receive:vi.fn()});
    const q=shareVisibleStream({key:"user:b",signal:b.signal,run,receive:vi.fn()});
    expect(run).not.toHaveBeenCalled();
    Object.defineProperty(document,"visibilityState",{configurable:true,value:"visible"});
    document.dispatchEvent(new Event("visibilitychange")); expect(run).toHaveBeenCalledTimes(2);
    a.abort();b.abort(); await Promise.all([p,q]);
  });

  it("replays the connection handshake for a later subscriber without replaying mutations", async () => {
    let emit: (value: string) => void = () => {};
    const run = vi.fn((signal: AbortSignal, receive: (value: string) => void) => {
      emit=receive; return new Promise<void>(resolve=>signal.addEventListener("abort",()=>resolve()));
    });
    const a=new AbortController(), b=new AbortController(); const late=vi.fn();
    const first=shareVisibleStream({key:"test:handshake",signal:a.signal,run,receive:vi.fn(),remember:(frame)=>frame==="connected"});
    emit("connected");emit("mutation");
    const second=shareVisibleStream({key:"test:handshake",signal:b.signal,run,receive:late});
    expect(late).toHaveBeenCalledExactlyOnceWith("connected");expect(run).toHaveBeenCalledTimes(1);
    a.abort();b.abort();await Promise.all([first,second]);
  });
});
