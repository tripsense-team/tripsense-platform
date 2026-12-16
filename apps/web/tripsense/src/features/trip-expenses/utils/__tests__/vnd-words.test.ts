import { describe, expect, it } from "vitest";
import {
  formatCompactBadgeMinor,
  formatMinorForInput,
  formatMoneyMinor,
  formatVndInWords,
  parseMajorInputToMinor,
  suggestVndQuickAmounts,
} from "../vnd-words";

describe("vnd-words & money formatting utilities", () => {
  it("converts VND amounts into natural Vietnamese words accurately", () => {
    expect(formatVndInWords(0)).toBe("không đồng");
    expect(formatVndInWords(10_000)).toBe("mười nghìn đồng");
    expect(formatVndInWords(21_000)).toBe("hai mươi mốt nghìn đồng");
    expect(formatVndInWords(24_000)).toBe("hai mươi tư nghìn đồng");
    expect(formatVndInWords(25_000)).toBe("hai mươi lăm nghìn đồng");
    expect(formatVndInWords(105_000)).toBe("một trăm lẻ năm nghìn đồng");
    expect(formatVndInWords(1_700_000)).toBe("một triệu bảy trăm nghìn đồng");
    expect(formatVndInWords(10_005_000)).toBe(
      "mười triệu không trăm lẻ năm nghìn đồng",
    );
    expect(formatVndInWords(-100)).toBe("");
    expect(formatVndInWords(Number.NaN)).toBe("");
  });

  it("formats VND and USD minor units cleanly", () => {
    expect(formatMoneyMinor(1_700_000, "VND", 0, "vi")).toBe("1.700.000 đ");
    expect(formatMoneyMinor(-350_000, "VND", 0, "vi")).toBe("-350.000 đ");
    expect(formatMoneyMinor(1250, "USD", 2, "en")).toBe("$12.50");
  });

  it("formats compact tile badges for VND", () => {
    expect(formatCompactBadgeMinor(0, "VND", 0, "vi")).toBe("");
    expect(formatCompactBadgeMinor(1_050_000, "VND", 0, "vi")).toBe("+1.05tr");
    expect(formatCompactBadgeMinor(-1_400_000, "VND", 0, "vi")).toBe("-1.4tr");
    expect(formatCompactBadgeMinor(350_000, "VND", 0, "vi")).toBe("+350k");
  });

  it("suggests quick .000 completions for short VND inputs", () => {
    expect(suggestVndQuickAmounts(170, "VND")).toEqual([
      170_000, 1_700_000, 17_000_000,
    ]);
    expect(suggestVndQuickAmounts(50, "VND")).toEqual([
      50_000, 500_000, 5_000_000,
    ]);
    expect(suggestVndQuickAmounts(170_000, "VND")).toEqual([]);
    expect(suggestVndQuickAmounts(170, "USD")).toEqual([]);
  });

  it("parses formatted input strings back to minor units", () => {
    expect(parseMajorInputToMinor("1.700.000", 0)).toBe(1_700_000);
    expect(parseMajorInputToMinor("12.50", 2)).toBe(1250);
    expect(formatMinorForInput(1_700_000, 0, "vi")).toBe("1.700.000");
    expect(formatMinorForInput(1250, 2, "en")).toBe("12.50");
  });
});
