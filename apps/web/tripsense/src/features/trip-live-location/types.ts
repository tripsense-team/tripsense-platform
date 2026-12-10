/** Group live location (trip-service). Shapes match `data` of the API envelope. */

export type TravelMode = "walk" | "moto" | "car";

export interface LiveMember {
  userId: string;
  lat: number;
  lng: number;
  accuracyM: number | null;
  speedMps: number | null;
  headingDeg: number | null;
  updatedAt: string;
  sharingUntil: string;
  stale: boolean;
}

export interface LiveMeetup {
  id: string;
  lat: number;
  lng: number;
  label: string | null;
  travelMode: TravelMode;
  setByUserId: string;
  setAt: string;
  expiresAt: string;
  /** Who said they are coming; absent from a server that does not ask. */
  goingUserIds?: string[];
  declinedUserIds?: string[];
}

/** A member's answer to "are you coming to this flag?". */
export type FlagAnswer = "going" | "declined" | "pending";

export interface LiveTravelMember {
  userId: string;
  distanceM: number;
  durationS: number;
  /** ROUTE = road distance; ESTIMATE = straight line. */
  source: "ROUTE" | "ESTIMATE";
}

export interface LiveTravel {
  mode: TravelMode;
  computedAt: string;
  members: LiveTravelMember[];
}

/** One member's route to the flag. `path` holds [lng, lat] pairs; null for a straight estimate. */
export interface LiveRoute {
  userId: string;
  source: "ROUTE" | "ESTIMATE";
  distanceM: number;
  durationS: number;
  computedAt: string;
  originLat: number;
  originLng: number;
  path: [number, number][] | null;
}

export interface LiveRoutes {
  serverTime: string;
  meetupId: string | null;
  mode: TravelMode | null;
  routes: LiveRoute[];
}

export interface LiveSnapshot {
  serverTime: string;
  members: LiveMember[];
  self: { sharing: boolean; sharingUntil: string | null };
  meetup: LiveMeetup | null;
  travel: LiveTravel | null;
}

export interface SharingState {
  sharing: boolean;
  expiresAt: string;
  serverTime: string;
}

export interface PositionPayload {
  lat: number;
  lng: number;
  accuracyM?: number;
  speedMps?: number;
  headingDeg?: number;
}

export interface MeetupPayload {
  lat: number;
  lng: number;
  label?: string;
  travelMode: TravelMode;
}

export type SharingDuration = 15 | 30 | 60;

/** One result while typing an address; resolve it to get its coordinates. */
export interface AddressSuggestion {
  placeId: string;
  /** Short line: the house number and street, or the name of the place. */
  title: string;
  /** The full address, as shown under the title. */
  address: string;
}

export interface ResolvedAddress extends AddressSuggestion {
  lat: number;
  lng: number;
}
