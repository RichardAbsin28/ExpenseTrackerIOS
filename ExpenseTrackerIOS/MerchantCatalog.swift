import Foundation

/// Reviewed generic merchant names from the twelve categorized sections of
/// the private workbook. The source ledger is not a bundled resource.
enum MerchantCatalog {
    static let workbook: [Category: [String]] = [
        .food: [
            "AJ's Stacked Burgers", "All'Antico Vinaio", "Amami San Sushi", "Amami Sushi",
            "Beautea", "Ben Tre", "Boiling Point", "Bonchon", "Breakfast Little",
            "Ca Phe Haru", "Cafe Bunh Mi", "Cafe De Casa", "Caffe Central", "Caffe Del Doge",
            "Cheesecake Factory", "Chick-fil-A", "Chipotle", "Chow King",
            "Compton's Coffee House", "Curry Hyuga", "Daeho", "Deadeye Coffee", "Dead Eye Coffee",
            "Deux Crane", "Deux Cranes", "DoorDash", "Dutch Bros", "Equator Coffee",
            "Equator Coffees", "Farine De Roma", "Fieldworks", "Gialina", "Gialiana Pizzeria",
            "Go Fish Poke Bar", "H Mart", "HMart", "Haru Lab Coffee", "Himawari Ramen",
            "Hui Lau Shan", "Hutchins BBQ", "Ichika Sushi", "Ichicka Sushi", "In-N-Out",
            "In N Out", "J&J Liquor", "JJ Liquor", "Jagalchi", "Kuma Sushi", "La Hacienda",
            "Lac Coffee", "Ladle Leaf", "Little Luca's", "Marufuku", "McDonald's",
            "Mendocino Farms", "Millbrae Pancake House", "Molly Tea", "Mumu Hot Pot",
            "Naan Point", "Nick the Greek", "Nothing Bundt Cakes", "Nugget",
            "Original Joe's", "Palmetto Bowls", "Philz", "Philz Coffee", "Philz Coffe",
            "Popeyes", "Ramen Nagi", "Rintaro", "Rossopomodoro", "Safeway", "San Chen Boba",
            "Senor Sisig", "Senior Sisig", "Slice House", "Starbucks", "St Frank",
            "Superduper Burger", "Suruki Supermarket", "Sweet Citrus", "TP Tea", "Teaspoon",
            "Teleferic Barcelona", "Texas Roadhouse", "Thai Paradise", "The Habit",
            "The Sarap Shop", "Tokyo Sando", "Tong Sui", "Tony G's Pizza", "Toto's Pizza",
            "Totos Pizza", "Trader Joe's", "Uber Eats", "Waiahole Poi Factory", "Whole Foods",
            "WholeFoods", "Wingstop", "Yard House", "Yumee Katsu", "Zephyr Mediterranean"
        ],
        .shopping: [
            "ABC Store", "Abercrombie & Fitch", "Aloha Bags", "Amazon", "Best Buy",
            "Costco", "Daiso", "Dyson", "Eldorado GG", "Gap", "Jellycat", "Kinokuniya",
            "Kohls", "Kohl's", "Lulu Lemon", "Lululemon", "Malin Goetz", "Marshalls",
            "Marhsalls", "MyMusicSheet", "Nespresso", "New Balance", "Nintendo",
            "North Face", "The North Face", "PacSun", "Patagonia", "PlayStation",
            "Pop Mart", "Popmart", "REI", "Ross", "SanDisk", "Sephora", "Steam",
            "Stussy", "Sunglasses Hut", "T&C Surf", "Target", "Uniqlo",
            "Urban Outfitters", "Walmart", "Zara", "eRenterPlan"
        ],
        .subscriptions: [
            "Amazon Prime", "ClassPass", "Claude", "Costco Executive", "Crunchyroll",
            "Deepstash", "Disney+", "Music Notes", "Netflix", "Preply", "Quick Quack Car Wash",
            "Sony PS Plus", "Spotify", "YouTube"
        ],
        .travel: [
            "Alilaguna", "Autoline Toscane", "Costco Gas", "Fandango",
            "Holafly", "Hyatt", "PrizePicks", "Prize Picks", "Round1", "Uber"
        ]
    ]

    /// Common merchant names and aliases, including the PRD's acceptance examples.
    static let common: [Category: [String]] = [
        .rentUtilities: ["PG&E", "Pacific Gas and Electric", "Xfinity", "Comcast"],
        .food: [
            "Starbucks Coffee", "Philz Coffees", "UberEats", "TPumps", "85C Bakery",
            "Peet's Coffee", "Peet's", "Panda Express", "Domino's", "Dunkin'",
            "Subway", "Taco Bell", "Shake Shack", "Whole Foods Market"
        ],
        .shopping: ["Nike", "Under Armour", "Adidas", "Apple Store", "eBay", "Macy's"],
        .subscriptions: [
            "Amazon Music", "Class Pass", "Disney Plus", "Apple Music", "Apple One",
            "iCloud", "PlayStation Plus", "YouTube Premium", "Hulu", "HBO Max"
        ],
        .travel: ["Uber Trip", "Lyft", "Airbnb", "United Airlines", "Delta Air Lines", "Southwest Airlines"]
    ]
}
