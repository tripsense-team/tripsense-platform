/** One transport per authenticated scope in a tab; hidden tabs release HTTP/1 connections. */
interface Subscription<T> {
  receive: (value: T) => void;
  resume?: () => void;
  resolve: () => void;
  reject: (error: unknown) => void;
  cleanup: () => void;
}

interface SharedStream<T> {
  subscribers: Set<Subscription<T>>;
  controller: AbortController | null;
  dispose: () => void;
  start: () => void;
  replay?: T;
}

const streams = new Map<string, SharedStream<unknown>>();

export function shareVisibleStream<T>(options: {
  key: string;
  signal: AbortSignal;
  run: (signal: AbortSignal, emit: (value: T) => void) => Promise<void>;
  receive: (value: T) => void;
  resume?: () => void;
  remember?: (value: T) => boolean;
}): Promise<void> {
  if (options.signal.aborted) return Promise.resolve();
  let stream = streams.get(options.key) as SharedStream<T> | undefined;
  if (!stream) {
    const subscribers = new Set<Subscription<T>>();
    const created: SharedStream<T> = {
      subscribers,
      controller: null,
      dispose() {
        created.controller?.abort();
        created.controller = null;
        if (typeof document !== "undefined") document.removeEventListener("visibilitychange", visibility);
        streams.delete(options.key);
      },
      start() {
        if (created.controller || subscribers.size === 0 ||
          (typeof document !== "undefined" && document.visibilityState === "hidden")) return;
        const controller = new AbortController();
        created.controller = controller;
        const finish = (error?: unknown) => {
          // Pausing a hidden tab keeps subscriptions alive for the next visible session.
          if (controller.signal.aborted) return;
          const listeners = [...subscribers];
          created.dispose();
          subscribers.clear();
          for (const listener of listeners) {
            listener.cleanup();
            if (error) listener.reject(error); else listener.resolve();
          }
        };
        void options.run(controller.signal, (value) => {
          if (options.remember?.(value)) created.replay = value;
          for (const listener of [...subscribers]) listener.receive(value);
        }).then(() => finish(), finish);
      },
    };
    const visibility = () => {
      if (document.visibilityState === "hidden") {
        created.controller?.abort();
        created.controller = null;
      } else {
        for (const listener of [...subscribers]) listener.resume?.();
        created.start();
      }
    };
    if (typeof document !== "undefined") document.addEventListener("visibilitychange", visibility);
    stream = created;
    streams.set(options.key, created as SharedStream<unknown>);
  }
  const shared = stream;
  return new Promise<void>((resolve, reject) => {
    const abort = () => {
      shared.subscribers.delete(subscription);
      subscription.cleanup();
      resolve();
      if (shared.subscribers.size === 0) shared.dispose();
    };
    const subscription: Subscription<T> = {
      receive: options.receive, resume: options.resume, resolve, reject,
      cleanup: () => options.signal.removeEventListener("abort", abort),
    };
    shared.subscribers.add(subscription);
    if (shared.replay !== undefined) subscription.receive(shared.replay);
    options.signal.addEventListener("abort", abort, { once: true });
    shared.start();
  });
}
