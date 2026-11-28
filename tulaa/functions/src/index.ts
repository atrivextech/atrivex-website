import { initializeApp } from 'firebase-admin/app';
import { setGlobalOptions } from 'firebase-functions/v2';

initializeApp();

// Mumbai region keeps data in India and latency low. maxInstances caps cost on the Blaze plan.
setGlobalOptions({ region: 'asia-south1', maxInstances: 10 });

export { createMandi } from './mandis/createMandi';
export { addFarmer, setFarmerStatus } from './farmers/addFarmer';
export { postLedgerEntry } from './ledger/postLedgerEntry';
export { redeemActivationCode } from './billing/redeemActivationCode';
export { generateActivationCodes, revokeActivationCode } from './billing/adminCodes';
export { fetchDailyPrices } from './prices/fetchDailyPrices';
export { dailyReminders } from './reminders/dailyReminders';
