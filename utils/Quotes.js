// Real quotes, each with who said it. Shown on the login and lock screens (a new one each time).
// Kept to short, well-sourced lines; the SDDM theme uses this same file (packaging/sddm/wernix/Quotes.js is a link to it).
.pragma library

var all = [
    ["Talk is cheap. Show me the code.", "Linus Torvalds"],
    ["Premature optimization is the root of all evil.", "Donald Knuth"],
    ["Programs must be written for people to read, and only incidentally for machines to execute.", "Abelson & Sussman"],
    ["Simplicity is prerequisite for reliability.", "Edsger Dijkstra"],
    ["Make it work, make it right, make it fast.", "Kent Beck"],
    ["Controlling complexity is the essence of computer programming.", "Brian Kernighan"],
    ["Debugging is twice as hard as writing the code in the first place.", "Brian Kernighan"],
    ["The best way to predict the future is to invent it.", "Alan Kay"],
    ["A language that doesn't affect the way you think about programming is not worth knowing.", "Alan Perlis"],
    ["Those who don't understand Unix are condemned to reinvent it, poorly.", "Henry Spencer"],
    ["There are only two hard things in computer science: cache invalidation and naming things.", "Phil Karlton"],
    ["The function of good software is to make the complex appear to be simple.", "Grady Booch"],
    ["Any sufficiently advanced technology is indistinguishable from magic.", "Arthur C. Clarke"],
    ["Design is not just what it looks like and feels like. Design is how it works.", "Steve Jobs"],
    ["The only way to do great work is to love what you do.", "Steve Jobs"],
    ["Stay hungry. Stay foolish.", "Whole Earth Catalog"],
    ["Less, but better.", "Dieter Rams"],
    ["Perfection is achieved, not when there is nothing more to add, but when there is nothing left to take away.", "Antoine de Saint-Exupéry"],
    ["Have no fear of perfection; you'll never reach it.", "Salvador Dalí"],
    ["Imagination is more important than knowledge.", "Albert Einstein"],
    ["Genius is one percent inspiration and ninety-nine percent perspiration.", "Thomas Edison"],
    ["Well begun is half done.", "Aristotle"],
    ["We are what we repeatedly do. Excellence, then, is not an act, but a habit.", "Will Durant"],
    ["The unexamined life is not worth living.", "Socrates"],
    ["I think, therefore I am.", "René Descartes"],
    ["He who has a why to live can bear almost any how.", "Friedrich Nietzsche"],
    ["The limits of my language mean the limits of my world.", "Ludwig Wittgenstein"],
    ["Waste no more time arguing about what a good man should be. Be one.", "Marcus Aurelius"],
    ["What stands in the way becomes the way.", "Marcus Aurelius"],
    ["A journey of a thousand miles begins with a single step.", "Lao Tzu"],
    ["Nature does not hurry, yet everything is accomplished.", "Lao Tzu"],
    ["Everything flows.", "Heraclitus"],
    ["Fall seven times, stand up eight.", "Japanese proverb"],
    ["Do what you can, with what you have, where you are.", "Theodore Roosevelt"],
    ["Not all those who wander are lost.", "J. R. R. Tolkien"],
    ["We are all in the gutter, but some of us are looking at the stars.", "Oscar Wilde"],
    ["Hope is the thing with feathers that perches in the soul.", "Emily Dickinson"],
    ["The only thing we have to fear is fear itself.", "Franklin D. Roosevelt"]
];

// One quote chosen at random: [text, author].
function random() { return all[Math.floor(Math.random() * all.length)]; }
