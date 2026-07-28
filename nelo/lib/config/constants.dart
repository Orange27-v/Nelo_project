const double kDefaultBorderRadius = 8.0;

// Buttons are pills (StadiumBorder) — no fixed radius applies.

/// Placeholder mutual-sync count, used until real sync data exists.
const int kDefaultMutualSyncs = 150;

/// Button height. Above Android's 48dp minimum touch target and iOS's 44pt,
/// without the oversized feel of the previous padding-derived 59.
const double kButtonHeight = 50.0;

// Floating action buttons are full circles (CircleBorder) at every size —
// no fixed radius applies.

// --- Withdrawal limits ---
// Paystack is only a pipe: it will happily process anything we send it, so
// these bounds have to be enforced here and again on the backend before the
// transfer is initiated.

/// Smallest payout we will process, in naira.
const double kMinWithdrawal = 500;

/// Largest single payout, in naira.
const double kMaxWithdrawal = 30000;

/// The content margin every screen is laid out on.
///
/// Cards, lists, titles and headers all start here, so a card on the home
/// screen lines up with the same card on the wallet screen and with the icons
/// in the header above it.
const double kScreenPadding = 16.0;

/// Extra inset for header icons, on top of the optical margin their tap
/// target already provides.
///
/// A 48 tap target around a 16 glyph puts the glyph exactly on
/// [kScreenPadding]. That reads as flush with the edge, so the glyphs are
/// nudged this much further in — which also brings the notification badge,
/// which overhangs the bell, back to sitting on the margin instead of past it.
const double kHeaderIconInset = 4.0;

/// Where the leading header glyph — the back chevron — sits, measured from
/// the screen edge.
const double kHeaderIconEdge = kScreenPadding + kHeaderIconInset;

/// The trailing cluster sits a little further in than the back chevron.
///
/// Two glyphs side by side read heavier than one, and the unread badge
/// overhangs the bell, so the settings and notification icons need the extra
/// breathing room the chevron does not.
const double kHeaderActionInset = kHeaderIconInset + 3;

/// Where the trailing header glyphs sit, measured from the screen edge.
const double kHeaderActionEdge = kScreenPadding + kHeaderActionInset;

/// Reward for one verified connection, in naira.
const double kSyncRewardAmount = 25;

/// Days a connection must hold before its reward clears.
///
/// This is a condition, not a payment delay. The reward is for a connection
/// that lasts, so it clears only if the window elapses with the connection
/// still standing — if the customer unsyncs or blocks inside the window, the
/// reward is forfeited rather than merely postponed. See PendingReward.
///
/// Nothing is ever clawed back after it clears: retroactive debits destroy
/// trust faster than anything else we could do, so the window is the only
/// enforcement point.
const int kEarningsClearanceDays = 5;

// NOTE: We are using 'loremflickr.com' with the 'lock=' parameter.
// The 'lock' number ensures that even though the URL generates a random image,
// it stays consistent for that specific item (it won't change every time you scroll).

const List<Map<String, dynamic>> kAllBusinesses = [
  {
    'name': 'Emeka Fashion',
    'category': 'Clothing',
    // Profile Image: Square
    'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
    'address': '123 Main St, Lagos',
    'products': ['Shirts', 'Trousers', 'Shoes'],
    'info': 'High-quality fashion for men and women.',
    'status': [
      {
        'type': 'image',
        // Story Image: Vertical Aspect Ratio (9:16 approx)
        'url': 'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?w=600&auto=format&fit=crop&q=80',
        'caption': 'New Summer Collection is here!',
        'duration': 6
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1489987707025-afc232f7ea0f?w=600&auto=format&fit=crop&q=80',
        'caption': 'Limited edition drops every Friday',
        'duration': 5
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=600&auto=format&fit=crop&q=80',
        'caption': 'Shop now. Thank you Lagos!',
        'duration': 7
      },
    ]
  },
  {
    'name': "Anna's Bakery",
    'category': 'Food',
    'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
    'address': '789 Allen Ave, Ikeja',
    'products': ['Bread', 'Cakes', 'Pastries'],
    'info': 'Freshly baked goods every day.',
    'status': [
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=600&auto=format&fit=crop&q=80',
        'caption': 'Fresh croissants out the oven!',
        'duration': 5
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=600&auto=format&fit=crop&q=80',
        'caption': 'Custom birthday cakes available',
        'duration': 6
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=600&auto=format&fit=crop&q=80',
        'caption': 'Thank you for 5 amazing years!',
        'duration': 8
      },
    ]
  },
  {
    'name': 'D\'Fresh Logistics',
    'category': 'Logistics',
    'image': 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=400&auto=format&fit=crop&q=80',
    'address': '456 Broad St, Lagos',
    'products': ['Local Delivery', 'Interstate Delivery'],
    'info': 'Fast and reliable logistics services.',
    'status': [
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1566576721346-d4a3b4eaeb55?w=600&auto=format&fit=crop&q=80',
        'caption': 'Now hiring riders in Lagos & Abuja',
        'duration': 7
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1580674684081-7617fbf3d745?w=600&auto=format&fit=crop&q=80',
        'caption': 'Same-day delivery now live!',
        'duration': 5
      },
    ]
  },
  {
    'name': 'Tech Hub',
    'category': 'Technology',
    'image': 'https://images.unsplash.com/photo-1531427186611-ecfd6d936c79?w=400&auto=format&fit=crop&q=80',
    'address': '101 Herbert Macaulay Way, Yaba',
    'products': ['Laptops', 'Phones', 'Accessories'],
    'info': 'Your one-stop shop for all things tech.',
    'status': [
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?w=600&auto=format&fit=crop&q=80',
        'caption': 'iPhone 16 Series now in stock!',
        'duration': 6
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=600&auto=format&fit=crop&q=80',
        'caption': 'MacBook Pro M3 available',
        'duration': 5
      },
    ]
  },
  {
    'name': 'Glamour & Style',
    'category': 'Beauty',
    'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    'address': '212 Awolowo Rd, Ikoyi',
    'products': ['Makeup', 'Skincare', 'Hair products'],
    'info': 'Look and feel your best.',
    'status': [
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1522337360788-8b13dee7a37e?w=600&auto=format&fit=crop&q=80',
        'caption': 'New Fenty Beauty drop!',
        'duration': 6
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1560066984-138dadb4c035?w=600&auto=format&fit=crop&q=80',
        'caption': 'Book your makeover session',
        'duration': 5
      },
    ]
  },
  {
    'name': 'FitLife Gym',
    'category': 'Fitness',
    'image': 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=400&auto=format&fit=crop&q=80',
    'address': '404 Admiralty Way, Lekki',
    'products': ['Gym membership', 'Personal training', 'Yoga classes'],
    'info': 'Get fit, stay healthy.',
    'status': [
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=600&auto=format&fit=crop&q=80',
        'caption': 'New year, new you! Join today',
        'duration': 7
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1540497077202-7c8a3999166f?w=600&auto=format&fit=crop&q=80',
        'caption': 'Morning yoga starts 6 AM',
        'duration': 5
      },
    ]
  },
  {
    'name': 'The Daily Grind',
    'category': 'Coffee',
    'image': 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&auto=format&fit=crop&q=80',
    'address': '232 Akin Olugbade St, Victoria Island',
    'products': ['Espresso', 'Latte', 'Cappuccino'],
    'info': 'Your daily dose of caffeine.',
    'status': [
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?w=600&auto=format&fit=crop&q=80',
        'caption': 'Try our new Caramel Cloud Latte',
        'duration': 6
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=600&auto=format&fit=crop&q=80',
        'caption': 'Open till midnight today!',
        'duration': 5
      },
    ]
  },
  {
    'name': 'GreenLeaf Organics',
    'category': 'Groceries',
    'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&auto=format&fit=crop&q=80',
    'address': '707 Ajose Adeogun St, Victoria Island',
    'products': ['Fruits', 'Vegetables', 'Dairy'],
    'info': 'Fresh and organic groceries.',
    'status': [
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1610832958506-aa56368176cf?w=600&auto=format&fit=crop&q=80',
        'caption': 'Fresh farm produce just arrived!',
        'duration': 5
      },
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?w=600&auto=format&fit=crop&q=80',
        'caption': 'Organic avocados back in stock!',
        'duration': 6
      },
    ]
  },
  {
    'name': 'AutoCare Experts',
    'category': 'Automotive',
    'image': 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=400&auto=format&fit=crop&q=80',
    'address': '303 Adeola Odeku St, Victoria Island',
    'products': ['Car wash', 'Oil change', 'Tire repair'],
    'info': 'Expert care for your car.',
    'status': [
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1520340356584-f9917d1eea6f?w=600&auto=format&fit=crop&q=80',
        'caption': 'Weekend special: Full detailing ₦25,000',
        'duration': 7
      },
    ]
  },
  {
    'name': 'The Flower Shop',
    'category': 'Gifts',
    'image': 'https://images.unsplash.com/photo-1561181286-d3fee7d55364?w=400&auto=format&fit=crop&q=80',
    'address': '999 Idowu Taylor St, Victoria Island',
    'products': ['Bouquets', 'Plants', 'Vases'],
    'info': 'Say it with flowers.',
    'status': [
      {
        'type': 'image',
        'url': 'https://images.unsplash.com/photo-1526047932273-341f2a7631f9?w=600&auto=format&fit=crop&q=80',
        'caption': 'Valentine pre-orders now open!',
        'duration': 8
      },
    ]
  },
];

// Optional: For testing sync requests (businesses without status)
const List<Map<String, dynamic>> kSyncRequests = [
  // 1-11 (Existing)
  {
    'name': 'Pet Haven',
    'category': 'Pets',
    'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
    'address': '606 Ozumba Mbadiwe Ave, Victoria Island',
    'products': ['Pet food', 'Toys', 'Grooming'],
    'info': 'Everything your pet needs.'
  },
  {
    'name': 'Home Decor Inc.',
    'category': 'Home',
    'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
    'address': '505 Banana Island Rd, Ikoyi',
    'products': ['Furniture', 'Lighting', 'Rugs'],
    'info': 'Beautify your home.'
  },
  {
    'name': 'The Book Nook',
    'category': 'Books',
    'image': 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=400&auto=format&fit=crop&q=80',
    'address': '12 University Rd, Akoka',
    'products': ['Fiction', 'Textbooks', 'Stationery'],
    'info': 'Fuel your mind with great reads.'
  },
  {
    'name': 'Gadget Galaxy',
    'category': 'Electronics',
    'image': 'https://images.unsplash.com/photo-1531427186611-ecfd6d936c79?w=400&auto=format&fit=crop&q=80',
    'address': '21 Computer Village, Ikeja',
    'products': ['Smartphones', 'Tablets', 'Headphones'],
    'info': 'Latest tech at the best prices.'
  },
  {
    'name': 'Lagos Art House',
    'category': 'Art',
    'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    'address': '88 Nike Art Gallery Rd, Lekki',
    'products': ['Paintings', 'Sculptures', 'Workshops'],
    'info': 'Celebrating African creativity.'
  },
  {
    'name': 'Kiddies Kingdom',
    'category': 'Toys',
    'image': 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=400&auto=format&fit=crop&q=80',
    'address': '45 Adeniran Ogunsanya St, Surulere',
    'products': ['Educational toys', 'Dolls', 'Games'],
    'info': 'Fun for every child.'
  },
  {
    'name': 'Wellness Pharmacy',
    'category': 'Health',
    'image': 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&auto=format&fit=crop&q=80',
    'address': '101 Bodija Rd, Ibadan',
    'products': ['Vitamins', 'First Aid', 'Prescriptions'],
    'info': 'Your health is our priority.'
  },
  {
    'name': 'Urban Soles',
    'category': 'Fashion',
    'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&auto=format&fit=crop&q=80',
    'address': 'Shop C4, Palms Mall, Lekki',
    'products': ['Sneakers', 'Boots', 'Sandals'],
    'info': 'Step out in style with premium footwear.'
  },
  {
    'name': 'Taste of Naija',
    'category': 'Restaurant',
    'image': 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=400&auto=format&fit=crop&q=80',
    'address': '22 Isaac John St, Ikeja GRA',
    'products': ['Jollof Rice', 'Pounded Yam', 'Suya'],
    'info': 'Authentic Nigerian cuisine.'
  },
  {
    'name': 'Melody Instruments',
    'category': 'Music',
    'image': 'https://images.unsplash.com/photo-1561181286-d3fee7d55364?w=400&auto=format&fit=crop&q=80',
    'address': '15 Allen Avenue, Ikeja',
    'products': ['Guitars', 'Keyboards', 'Drums'],
    'info': 'Play the music you love.'
  },
  {
    'name': 'Sunny Side Solar',
    'category': 'Energy',
    'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
    'address': 'Plot 5, Trans Amadi, Port Harcourt',
    'products': ['Solar Panels', 'Inverters', 'Batteries'],
    'info': 'Sustainable power solutions.'
  },
  // 12-60 (New additions)
  {
    'name': 'Sparkle Cleaners',
    'category': 'Services',
    'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
    'address': '12 Admiralty Way, Lekki Phase 1',
    'products': ['Dry Cleaning', 'Laundry', 'Home Cleaning'],
    'info': 'We make your clothes and home sparkle.'
  },
  {
    'name': 'BuildRight Hardware',
    'category': 'Construction',
    'image': 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=400&auto=format&fit=crop&q=80',
    'address': '45 Othelllo St, Alaba International',
    'products': ['Cement', 'Drills', 'Plumbing'],
    'info': 'Quality materials for solid foundations.'
  },
  {
    'name': 'Green Thumb Gardens',
    'category': 'Gardening',
    'image': 'https://images.unsplash.com/photo-1531427186611-ecfd6d936c79?w=400&auto=format&fit=crop&q=80',
    'address': '8 Lateef Jakande Rd, Agidingbi',
    'products': ['Plants', 'Pots', 'Landscaping'],
    'info': 'Bringing nature to your doorstep.'
  },
  {
    'name': 'SecureTech Systems',
    'category': 'Security',
    'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    'address': '90 Awolowo Way, Ikeja',
    'products': ['CCTV', 'Electric Fences', 'Alarms'],
    'info': 'Protecting what matters most.'
  },
  {
    'name': "Scholar's Choice",
    'category': 'Education',
    'image': 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=400&auto=format&fit=crop&q=80',
    'address': '33 University Road, Yaba',
    'products': ['Tutoring', 'Exam Prep', 'Stationery'],
    'info': 'Empowering the next generation.'
  },
  {
    'name': 'Event Horizons',
    'category': 'Events',
    'image': 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&auto=format&fit=crop&q=80',
    'address': 'Civic Center, Victoria Island',
    'products': ['Event Planning', 'Decor', 'Rentals'],
    'info': 'Creating unforgettable memories.'
  },
  {
    'name': 'Print Pro Lagos',
    'category': 'Printing',
    'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&auto=format&fit=crop&q=80',
    'address': 'Shomolu Printing Hub, Lagos',
    'products': ['Business Cards', 'Banners', 'Flyers'],
    'info': 'High quality prints, fast delivery.'
  },
  {
    'name': 'Naija Travels',
    'category': 'Travel',
    'image': 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=400&auto=format&fit=crop&q=80',
    'address': 'MMIA Airport Road, Ikeja',
    'products': ['Flight Tickets', 'Visa Assistance', 'Tours'],
    'info': 'Explore the world with ease.'
  },
  {
    'name': 'GameZone Arena',
    'category': 'Gaming',
    'image': 'https://images.unsplash.com/photo-1561181286-d3fee7d55364?w=400&auto=format&fit=crop&q=80',
    'address': 'Leisure Mall, Surulere',
    'products': ['Consoles', 'Video Games', 'Accessories'],
    'info': 'Level up your gaming experience.'
  },
  {
    'name': 'FixIt Mobile',
    'category': 'Repair',
    'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
    'address': 'Saka Tinubu St, Victoria Island',
    'products': ['Screen Repair', 'Battery Replacement', 'Unlocking'],
    'info': 'Expert mobile repairs while you wait.'
  },
  {
    'name': 'Sweet Tooth Confectionery',
    'category': 'Food',
    'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
    'address': 'GRA, Ikeja',
    'products': ['Chocolates', 'Candies', 'Desserts'],
    'info': 'Satisfy your sugar cravings.'
  },
  {
    'name': 'Luxury Rides',
    'category': 'Automotive',
    'image': 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=400&auto=format&fit=crop&q=80',
    'address': 'Akin Adesola St, Victoria Island',
    'products': ['Car Rental', 'Chauffeur Service', 'Sales'],
    'info': 'Drive in comfort and style.'
  },
  {
    'name': 'Vision Opticals',
    'category': 'Health',
    'image': 'https://images.unsplash.com/photo-1531427186611-ecfd6d936c79?w=400&auto=format&fit=crop&q=80',
    'address': 'Broad Street, Lagos Island',
    'products': ['Eye Tests', 'Frames', 'Contact Lenses'],
    'info': 'See the world clearly.'
  },
  {
    'name': 'Denim & Co.',
    'category': 'Fashion',
    'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    'address': 'Ikeja City Mall, Ikeja',
    'products': ['Jeans', 'Jackets', 'Shorts'],
    'info': 'Timeless denim for everyone.'
  },
  {
    'name': 'Office Mate',
    'category': 'Office',
    'image': 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=400&auto=format&fit=crop&q=80',
    'address': 'Marina, Lagos Island',
    'products': ['Chairs', 'Desks', 'File Cabinets'],
    'info': 'Productivity starts with comfort.'
  },
  {
    'name': "Bayo's Barbershop",
    'category': 'Beauty',
    'image': 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&auto=format&fit=crop&q=80',
    'address': 'Fola Osibo, Lekki Phase 1',
    'products': ['Haircuts', 'Shaves', 'Dyeing'],
    'info': 'Sharp looks for sharp men.'
  },
  {
    'name': 'Aqua Pure Water',
    'category': 'Services',
    'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&auto=format&fit=crop&q=80',
    'address': 'Isolo Industrial Estate',
    'products': ['Bottled Water', 'Dispensers', 'Delivery'],
    'info': 'Pure hydration delivered.'
  },
  {
    'name': 'Crypto Consult',
    'category': 'Finance',
    'image': 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=400&auto=format&fit=crop&q=80',
    'address': 'Eko Atlantic City',
    'products': ['Consulting', 'Trading', 'Workshops'],
    'info': 'Navigating the future of finance.'
  },
  {
    'name': 'Yoga Zen',
    'category': 'Fitness',
    'image': 'https://images.unsplash.com/photo-1561181286-d3fee7d55364?w=400&auto=format&fit=crop&q=80',
    'address': 'Banana Island, Ikoyi',
    'products': ['Classes', 'Mats', 'Apparel'],
    'info': 'Find your inner peace.'
  },
  {
    'name': 'Party Poppers',
    'category': 'Events',
    'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
    'address': 'Opebi Road, Ikeja',
    'products': ['Balloons', 'Costumes', 'Supplies'],
    'info': 'Make every celebration pop.'
  },
  {
    'name': 'Techie Tots',
    'category': 'Education',
    'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
    'address': 'Yaba Tech Hub',
    'products': ['Coding Classes', 'Robotics', 'STEM Kits'],
    'info': 'Building future innovators.'
  },
  {
    'name': 'Leather Works',
    'category': 'Fashion',
    'image': 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=400&auto=format&fit=crop&q=80',
    'address': 'Aba Market, Abia (Lagos Branch)',
    'products': ['Bags', 'Belts', 'Wallets'],
    'info': 'Authentic handcrafted leather.'
  },
  {
    'name': 'Smoothie King',
    'category': 'Food',
    'image': 'https://images.unsplash.com/photo-1531427186611-ecfd6d936c79?w=400&auto=format&fit=crop&q=80',
    'address': 'Circle Mall, Lekki',
    'products': ['Smoothies', 'Juices', 'Acai Bowls'],
    'info': 'Blend of health and taste.'
  },
  {
    'name': 'Rapid Logistics',
    'category': 'Logistics',
    'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    'address': 'Apapa Wharf Road',
    'products': ['Freight', 'Cargo', 'Haulage'],
    'info': 'Moving businesses forward.'
  },
  {
    'name': 'Sound City Electronics',
    'category': 'Electronics',
    'image': 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=400&auto=format&fit=crop&q=80',
    'address': 'Alaba International Market',
    'products': ['Speakers', 'Home Theatre', 'DJ Gear'],
    'info': 'Feel the bass.'
  },
  {
    'name': 'Elite Realty',
    'category': 'Real Estate',
    'image': 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&auto=format&fit=crop&q=80',
    'address': 'Osborne Foreshore, Ikoyi',
    'products': ['Sales', 'Rentals', 'Property Management'],
    'info': 'Your dream home awaits.'
  },
  {
    'name': 'Craft Corner',
    'category': 'Art',
    'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&auto=format&fit=crop&q=80',
    'address': 'Freedom Park, Lagos Island',
    'products': ['Beads', 'Fabrics', 'Souvenirs'],
    'info': 'Handmade with love.'
  },
  {
    'name': 'Auto Parts Plus',
    'category': 'Automotive',
    'image': 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=400&auto=format&fit=crop&q=80',
    'address': 'Ladipo Market, Mushin',
    'products': ['Engines', 'Tires', 'Accessories'],
    'info': 'Genuine parts for every car.'
  },
  {
    'name': 'Fresh Catch Seafood',
    'category': 'Food',
    'image': 'https://images.unsplash.com/photo-1561181286-d3fee7d55364?w=400&auto=format&fit=crop&q=80',
    'address': 'Epe Fish Market',
    'products': ['Prawns', 'Fish', 'Crabs'],
    'info': 'Straight from the ocean.'
  },
  {
    'name': 'Tailor Made',
    'category': 'Fashion',
    'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
    'address': 'Tejuosho Market, Yaba',
    'products': ['Fabrics', 'Sewing', 'Alterations'],
    'info': 'Perfect fit guaranteed.'
  },
  {
    'name': 'Solar Power Naija',
    'category': 'Energy',
    'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
    'address': 'Wuse 2, Abuja',
    'products': ['Installations', 'Maintenance', 'Street Lights'],
    'info': 'Lighting up Nigeria.'
  },
  {
    'name': 'Digital Dreams',
    'category': 'Services',
    'image': 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=400&auto=format&fit=crop&q=80',
    'address': 'Co-Creation Hub, Yaba',
    'products': ['Web Design', 'SEO', 'Branding'],
    'info': 'Bringing your digital ideas to life.'
  },
  {
    'name': 'Pet Vet Clinic',
    'category': 'Pets',
    'image': 'https://images.unsplash.com/photo-1531427186611-ecfd6d936c79?w=400&auto=format&fit=crop&q=80',
    'address': 'Gbagada Phase 2',
    'products': ['Checkups', 'Vaccinations', 'Surgery'],
    'info': 'Compassionate care for your pets.'
  },
  {
    'name': 'Coffee Culture',
    'category': 'Coffee',
    'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    'address': 'Landmark Centre, Victoria Island',
    'products': ['Beans', 'Brewers', 'Mugs'],
    'info': 'For the love of coffee.'
  },
  {
    'name': 'Rugs & Carpets',
    'category': 'Home',
    'image': 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=400&auto=format&fit=crop&q=80',
    'address': 'Ikorodu Road',
    'products': ['Persian Rugs', 'Doormats', 'Carpeting'],
    'info': 'Comfort under your feet.'
  },
  {
    'name': 'Mobile Money Agent',
    'category': 'Finance',
    'image': 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&auto=format&fit=crop&q=80',
    'address': 'Every Street Corner, Lagos',
    'products': ['POS', 'Transfers', 'Bill Payments'],
    'info': 'Banking at your doorstep.'
  },
  {
    'name': 'Organic Beauty',
    'category': 'Beauty',
    'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&auto=format&fit=crop&q=80',
    'address': 'Magodo Shangisha',
    'products': ['Soaps', 'Oils', 'Scrubs'],
    'info': "Nature's secret to glowing skin."
  },
  {
    'name': 'Ice Cream Factory',
    'category': 'Food',
    'image': 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=400&auto=format&fit=crop&q=80',
    'address': 'Admiralty Way, Lekki',
    'products': ['Gelato', 'Sundaes', 'Shakes'],
    'info': 'Happiness in a scoop.'
  },
  {
    'name': 'Watch World',
    'category': 'Fashion',
    'image': 'https://images.unsplash.com/photo-1561181286-d3fee7d55364?w=400&auto=format&fit=crop&q=80',
    'address': 'Silverbird Galleria, VI',
    'products': ['Luxury Watches', 'Repairs', 'Straps'],
    'info': 'Time is luxury.'
  },
  {
    'name': 'Safe Travels',
    'category': 'Travel',
    'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
    'address': 'Jibowu Bus Terminal',
    'products': ['Bus Tickets', 'Logistics', 'Charters'],
    'info': 'Connecting Nigerian cities.'
  },
  {
    'name': 'Paint Depot',
    'category': 'Construction',
    'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
    'address': 'Coker, Orile',
    'products': ['Paints', 'Brushes', 'Mixing'],
    'info': 'Colour your world.'
  },
  {
    'name': 'Phone Village',
    'category': 'Electronics',
    'image': 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=400&auto=format&fit=crop&q=80',
    'address': 'Saka Tinubu, VI',
    'products': ['Used Phones', 'Swap', 'Accessories'],
    'info': 'Best deals on mobile devices.'
  },
  {
    'name': 'Bookworm Club',
    'category': 'Books',
    'image': 'https://images.unsplash.com/photo-1531427186611-ecfd6d936c79?w=400&auto=format&fit=crop&q=80',
    'address': 'Ikoyi Club 1938',
    'products': ['Book Club', 'Rentals', 'Events'],
    'info': 'Join the community of readers.'
  },
  {
    'name': 'Fitness First',
    'category': 'Fitness',
    'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    'address': 'Maryland Mall',
    'products': ['Supplements', 'Gear', 'Consultation'],
    'info': 'Fuel your workout.'
  },
  {
    'name': 'Agro Allied',
    'category': 'Agriculture',
    'image': 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=400&auto=format&fit=crop&q=80',
    'address': 'Ibadan Express Road',
    'products': ['Seeds', 'Fertilizer', 'Tools'],
    'info': 'Supporting Nigerian farmers.'
  },
  {
    'name': 'Kitchen King',
    'category': 'Home',
    'image': 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&auto=format&fit=crop&q=80',
    'address': 'Balogun Market',
    'products': ['Pots', 'Blenders', 'Cutlery'],
    'info': 'Everything for the modern kitchen.'
  },
  {
    'name': 'Security Plus',
    'category': 'Security',
    'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&auto=format&fit=crop&q=80',
    'address': 'Allen Avenue, Ikeja',
    'products': ['Safes', 'Locks', 'Guards'],
    'info': 'Peace of mind guaranteed.'
  },
  {
    'name': 'Music House',
    'category': 'Music',
    'image': 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=400&auto=format&fit=crop&q=80',
    'address': 'Muson Centre, Onikan',
    'products': ['Lessons', 'Instruments', 'Sheet Music'],
    'info': 'Nurturing musical talent.'
  },
  {
    'name': 'Clean Cut Lawn',
    'category': 'Gardening',
    'image': 'https://images.unsplash.com/photo-1561181286-d3fee7d55364?w=400&auto=format&fit=crop&q=80',
    'address': 'GRA, Ikeja',
    'products': ['Lawn Mowing', 'Trimming', 'Design'],
    'info': 'Your lawn, our passion.'
  },
];

const List<Map<String, dynamic>> kSyncedBusinesses = [
  {
    'name': 'Emeka Fashion',
    'category': 'Clothing',
    'image': 'https://picsum.photos/seed/men32/200',
    'date': '2023-10-27'
  },
  {
    'name': 'D\'Fresh Logistics',
    'category': 'Logistics',
    'image': 'https://picsum.photos/seed/women33/200',
    'date': '2023-10-26'
  },
  {
    'name': "Anna's Bakery",
    'category': 'Food',
    'image': 'https://picsum.photos/seed/women34/200',
    'date': '2023-10-25'
  },
  {
    'name': 'Tech Hub',
    'category': 'Technology',
    'image': 'https://picsum.photos/seed/men34/200',
    'date': '2023-10-24'
  },
  {
    'name': 'Gadget World',
    'category': 'Electronics',
    'image': 'https://picsum.photos/seed/men37/200',
    'date': '2023-10-23'
  },
  {
    'name': 'Book Haven',
    'category': 'Books',
    'image': 'https://picsum.photos/seed/women37/200',
    'date': '2023-10-22'
  },
];
