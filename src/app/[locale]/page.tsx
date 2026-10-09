import HeroSection from '@/components/HeroSection'
import DoctorLyncLaunch from '@/components/DoctorLyncLaunch'
import ServicesOverview from '@/components/ServicesOverview'
import WhyChooseUs from '@/components/WhyChooseUs'
import Testimonials from '@/components/Testimonials'
import CTASection from '@/components/CTASection'
import VideoSection from '@/components/VideoSection'

export function generateStaticParams() {
  return [
    { locale: 'en' },
    { locale: 'de' },
    { locale: 'kn' },
  ]
}

export default function Home() {
  return (
    <>
      <HeroSection />
      <DoctorLyncLaunch />
      <ServicesOverview />
      <WhyChooseUs />
      <VideoSection />
      <Testimonials />
      <CTASection />
    </>
  )
}
