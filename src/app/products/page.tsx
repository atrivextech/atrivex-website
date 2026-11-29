import { Metadata } from 'next'
import ProductsPageContent from '@/components/ProductsPageContent'

export const metadata: Metadata = {
  title: 'Our Products - Atrivex Technology',
  description: 'Explore Atrivex products: DoctorLync clinic management (now live), CropYard mandi khata, Coffer business expenses, CrowdPulse crowd forecasts, AtriWork, AtriEstates and more.',
}

export default function ProductsPage() {
  return <ProductsPageContent />
}
