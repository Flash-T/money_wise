import http from '@ohos.net.http';

export class ApiError extends Error {
  status: number = 0

  constructor(status: number, message: string) {
    super(message)
    this.status = status
  }
}

export class ApiClient {
  private baseUrl: string = 'http://192.168.0.34:8080/api'
  private token: string = ''

  setBaseUrl(baseUrl: string): void {
    this.baseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl
  }

  getBaseUrl(): string {
    return this.baseUrl
  }

  setToken(token: string): void {
    this.token = token
  }

  getToken(): string {
    return this.token
  }

  async get(path: string): Promise<string> {
    return this.request(path, http.RequestMethod.GET, '')
  }

  async post(path: string, body: Object): Promise<string> {
    return this.request(path, http.RequestMethod.POST, JSON.stringify(body))
  }

  async put(path: string, body: Object): Promise<string> {
    return this.request(path, http.RequestMethod.PUT, JSON.stringify(body))
  }

  async delete(path: string): Promise<string> {
    return this.request(path, http.RequestMethod.DELETE, '')
  }

  private async request(path: string, method: http.RequestMethod, body: string): Promise<string> {
    const request = http.createHttp()
    const headers: Record<string, string> = {
      'Content-Type': 'application/json'
    }
    if (this.token.length > 0) {
      headers['Authorization'] = `Bearer ${this.token}`
    }
    try {
      const response = await request.request(this.baseUrl + path, {
        method: method,
        header: headers,
        extraData: body,
        connectTimeout: 8000,
        readTimeout: 12000
      })
      const status = response.responseCode
      const result = response.result.toString()
      if (status >= 200 && status < 300) {
        return result
      }
      throw new ApiError(status, this.errorMessage(result, status))
    } catch (err) {
      if (err instanceof ApiError) {
        throw err
      }
      throw new ApiError(0, `无法连接后端：${this.baseUrl}。请确认后端已启动，手机和电脑在同一 Wi-Fi，并允许 8080 端口访问。`)
    } finally {
      request.destroy()
    }
  }

  private errorMessage(raw: string, status: number): string {
    try {
      const parsed = JSON.parse(raw) as Record<string, Object>
      const message = parsed['message']
      if (message !== undefined) {
        return message.toString()
      }
    } catch (err) {
      return `请求失败：${status}`
    }
    return `请求失败：${status}`
  }
}
