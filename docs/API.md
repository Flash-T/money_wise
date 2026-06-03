# Money Wise API

Base URL: `http://localhost:8080/api`

All protected endpoints require:

```http
Authorization: Bearer <jwt>
```

## Auth

- `POST /auth/register`
- `POST /auth/login`
- `GET /me`

## Profile

- `GET /profile`
- `PUT /profile`

## Categories

- `GET /categories`
- `POST /categories`
- `PUT /categories/{id}`
- `DELETE /categories/{id}`

## Bills

- `GET /bills`
- `POST /bills`
- `GET /bills/{id}`
- `PUT /bills/{id}`
- `DELETE /bills/{id}`
- `POST /bills/parse-text`

## Import

- `POST /import/wechat`
- `POST /import/alipay`
- `POST /import/file`
- `POST /import/screenshot`

## AI

- `POST /ai/analyze-bill`
- `POST /ai/purchase-decision`

## Reports

- `GET /reports/weekly`
- `GET /reports/monthly`

## Wishlist

- `GET /wishlist`
- `POST /wishlist`
- `PUT /wishlist/{id}`
- `DELETE /wishlist/{id}`

## Dashboard

- `GET /dashboard`
