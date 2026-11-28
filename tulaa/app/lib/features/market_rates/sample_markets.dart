import 'geo.dart';

/// A few arecanut markets with APPROXIMATE town-centre coordinates, for development only.
/// Replace with the full APMC market master (data/markets/README.md), loaded from Firestore
/// `markets/` and cached on the phone.
const sampleMarkets = <MarketPoint>[
  MarketPoint(id: 'karnataka__shimoga__shimoga', name: 'Shivamogga', district: 'Shivamogga', state: 'Karnataka', lat: 13.9299, lng: 75.5681),
  MarketPoint(id: 'karnataka__shimoga__sagar', name: 'Sagar', district: 'Shivamogga', state: 'Karnataka', lat: 14.1667, lng: 75.0333),
  MarketPoint(id: 'karnataka__shimoga__thirthahalli', name: 'Thirthahalli', district: 'Shivamogga', state: 'Karnataka', lat: 13.6889, lng: 75.2433),
  MarketPoint(id: 'karnataka__shimoga__bhadravathi', name: 'Bhadravathi', district: 'Shivamogga', state: 'Karnataka', lat: 13.8476, lng: 75.7050),
  MarketPoint(id: 'karnataka__davangere__channagiri', name: 'Channagiri', district: 'Davanagere', state: 'Karnataka', lat: 14.0247, lng: 75.9260),
  MarketPoint(id: 'karnataka__uttar-kannad__sirsi', name: 'Sirsi', district: 'Uttara Kannada', state: 'Karnataka', lat: 14.6195, lng: 74.8354),
  MarketPoint(id: 'karnataka__uttar-kannad__yellapur', name: 'Yellapur', district: 'Uttara Kannada', state: 'Karnataka', lat: 14.9637, lng: 74.7093),
  MarketPoint(id: 'karnataka__uttar-kannad__kumta', name: 'Kumta', district: 'Uttara Kannada', state: 'Karnataka', lat: 14.4251, lng: 74.4189),
  MarketPoint(id: 'karnataka__chikmagalur__koppa', name: 'Koppa', district: 'Chikkamagaluru', state: 'Karnataka', lat: 13.5306, lng: 75.3633),
  MarketPoint(id: 'karnataka__dakshin-kannad__puttur', name: 'Puttur', district: 'Dakshina Kannada', state: 'Karnataka', lat: 12.7593, lng: 75.2016),
  MarketPoint(id: 'karnataka__dakshin-kannad__mangalore', name: 'Mangaluru', district: 'Dakshina Kannada', state: 'Karnataka', lat: 12.9141, lng: 74.8560),
  MarketPoint(id: 'karnataka__tumkur__tumkur', name: 'Tumakuru', district: 'Tumakuru', state: 'Karnataka', lat: 13.3379, lng: 77.1173),
];
