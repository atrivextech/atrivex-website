import Image from 'next/image'

type PhoneMockupProps = {
  src: string
  alt: string
  className?: string
  priority?: boolean
}

/** A device frame around an app screenshot (9:16). Width is set by the caller via className. */
export default function PhoneMockup({ src, alt, className = '', priority = false }: PhoneMockupProps) {
  return (
    <div
      className={`relative rounded-[2rem] bg-gray-950 p-[6px] shadow-2xl shadow-black/40 ring-1 ring-white/10 ${className}`}
    >
      <div className="relative aspect-[9/16] overflow-hidden rounded-[1.6rem] bg-white">
        <Image src={src} alt={alt} fill sizes="(min-width: 1024px) 260px, 45vw" className="object-cover" priority={priority} />
      </div>
    </div>
  )
}
