const express = require("express");
const cors = require("cors");

const app = express();
app.use(cors());
app.use(express.json());

// Test API
app.get("/api/test", (req, res) => {
  res.json({ message: "Backend connected successfully 🚀" });
});

app.listen(5000, () => {
  console.log("Server running on http://localhost:5000");
});