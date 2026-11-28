/** One price row, normalised from any source. Prices are ₹/quintal converted to paise. */
export interface PriceRow {
  state: string;
  district: string;
  market: string;
  commodity: string;
  variety: string;
  grade: string;
  dayKey: string;
  minPaise: number;
  maxPaise: number;
  modalPaise: number;
  arrivalsQtl?: number | null;
}

export interface PriceSource {
  readonly id: string;
  /** Rows for one day. Implementations must page through the source themselves. */
  fetchDay(dayKey: string, states: string[]): Promise<PriceRow[]>;
}
