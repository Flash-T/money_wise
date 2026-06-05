import http from '@ohos.net.http';
import { DEFAULT_API_BASE_URL } from './AppConfig';

export class ApiError extends Error {
  status: number = 0

  constructor(status: number, message: string) {
    super(message)
    this.status = status
  }
}

export class ApiClient {
  private baseUrl: string = DEFAULT_API_BASE_URL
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

  async uploadFile(path: string, fileUri: string, fileName: string, contentType: string): Promise<string> {
    const request = http.createHttp()
    const headers: Record<string, string> = {}
    if (this.token.length > 0) {
      headers['Authorization'] = `Bearer ${this.token}`
    }
    try {
      const response = await request.request(this.baseUrl + path, {
        method: http.RequestMethod.POST,
        header: headers,
        multiFormDataList: [
          {
            name: 'file',
            contentType: contentType,
            remoteFileName: fileName,
            filePath: fileUri
          }
        ],
        connectTimeout: 12000,
        readTimeout: 30000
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
      throw new ApiError(0, '文件上传失败，请重新选择后再试。')
    } finally {
      request.destroy()
    }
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
      throw new ApiError(0, '服务暂时不可用，请稍后再试。')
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
      return this.fallbackMessage(status)
    }
    return this.fallbackMessage(status)
  }

  private fallbackMessage(status: number): string {
    if (status === 401 || status === 403) {
      return '登录状态已过期，请重新登录。'
    }
    if (status === 404) {
      return '服务暂时不可用，请稍后再试。'
    }
    if (status >= 500) {
      return '服务开小差了，请稍后再试。'
    }
    return `请求失败：${status}`
  }
}
