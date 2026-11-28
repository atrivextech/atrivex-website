import { Metadata } from 'next'
import Link from 'next/link'

export const metadata: Metadata = {
  title: 'Delete your CropYard account — Atrivex Technology',
  description: 'How to delete your CropYard account and what happens to your data.',
}

const h2 = 'text-xl font-semibold text-gray-900 dark:text-white'

export default function CropYardDeleteAccountPage() {
  return (
    <div className="pt-24 pb-20 px-4 sm:px-6 lg:px-8">
      <div className="max-w-3xl mx-auto">
        <h1 className="text-4xl font-bold mb-2">Delete your CropYard account</h1>
        <p className="text-gray-500 dark:text-gray-400 mb-10 text-sm">CropYard by Atrivex Technology Private Limited</p>

        <div className="prose prose-gray dark:prose-invert max-w-none text-gray-600 dark:text-gray-400 space-y-8">
          <section>
            <h2 className={h2}>In the app</h2>
            <ol className="list-decimal list-inside space-y-2">
              <li>Open CropYard and sign in with your mobile number.</li>
              <li>Go to <strong>Settings</strong>, then <strong>Delete my account</strong>.</li>
              <li>Confirm. Your account is deleted straight away.</li>
            </ol>
          </section>

          <section>
            <h2 className={h2}>Without the app</h2>
            <p>
              Email <a href="mailto:info@atrivextech.com?subject=Delete%20my%20CropYard%20account" className="text-primary-600 dark:text-primary-400 hover:underline">info@atrivextech.com</a>{' '}
              with the subject &quot;Delete my CropYard account&quot; and the mobile number you sign in with. We verify the request
              with an OTP call or SMS to that number and complete it within 30 days.
            </p>
          </section>

          <section>
            <h2 className={h2}>What is deleted</h2>
            <ul className="list-disc list-inside space-y-2">
              <li><strong>Immediately:</strong> your sign-in account, profile, language and notification settings.</li>
              <li><strong>Staff:</strong> your access to the mandi is removed. The mandi&apos;s own records stay with the mandi.</li>
              <li><strong>Farmers:</strong> the link between your app account and your farmer record is removed. Your account with a mandi is that mandi&apos;s business record; ask the mandi to correct or erase it.</li>
              <li><strong>Mandi owners:</strong> the mandi&apos;s records (farmers, ledger, bills, cheques, court cases, ID-card photos) are deleted after 30 days. Contact us within that time to cancel.</li>
              <li><strong>Kept:</strong> GST invoices for paid plans, for the period Indian tax law requires.</li>
            </ul>
            <p>
              More in the <Link href="/cropyard/privacy" className="text-primary-600 dark:text-primary-400 hover:underline">CropYard Privacy Policy</Link>.
            </p>
          </section>
        </div>
      </div>
    </div>
  )
}
