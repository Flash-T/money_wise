export class ApiClient {
  private baseUrl: string = 'http://127.0.0.1:8080/api'
  private token: string = ''

  setToken(token: string): void {
    this.token = token
  }

  getBaseUrl(): string {
    return this.baseUrl
  }

  authHeader(): string {
    return this.token.length > 0 ? `Bearer ${this.token}` : ''
  }
}
