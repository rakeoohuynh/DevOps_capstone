import axios from "axios"

// Mặc định gọi đường dẫn tương đối "/api":
//  - Localhost (npm start): CRA dev server proxy sang http://localhost:8000 (xem "proxy" trong package.json)
//  - Docker / VPS: Nginx proxy /api sang container backend
// Có thể ghi đè lúc build bằng biến REACT_APP_API_URL (vd: https://api.example.com/api)
const instance = axios.create({
    baseURL: process.env.REACT_APP_API_URL || "/api"
})

export default instance
