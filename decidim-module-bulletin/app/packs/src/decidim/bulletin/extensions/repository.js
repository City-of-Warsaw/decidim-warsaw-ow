const LOCALES = ["pl", "en"];

const adminPath = (path) => {
  const segment = window.location.pathname.split("/")[1];
  if (!LOCALES.includes(segment) || path.startsWith(`/${segment}/`)) {
    return path;
  }

  return `/${segment}${path}`;
};

// Constants
const API_ENDPOINTS = {
  FILES_LIST: adminPath("/admin/repository/files/files_list")
};

const DEFAULT_PAGINATION = {
  PAGE: 1,
  PER_PAGE: 10
};

const CONTENT_TYPE_FILTER = 'image';

// Utility functions
const buildApiUrl = (page, perPage) => {
  const url = new URL(API_ENDPOINTS.FILES_LIST, location.origin);
  url.searchParams.set('page', page.toString());
  url.searchParams.set('per_page', perPage.toString());
  url.searchParams.set('q[content_type_content_type_matches]', CONTENT_TYPE_FILTER);
  return url;
};

const normalizeFileUrl = (file) => {
  return {
    ...file,
    url: new URL(file.url, location.origin).href
  };
};

const processApiResponse = (data) => {
  if (!data || !data.files) {
    return { files: [], total: 0 };
  }
  
  return {
    ...data,
    files: data.files.map(normalizeFileUrl)
  };
};

// Main API class
class FileRepository {
  static async fetchFiles(page = DEFAULT_PAGINATION.PAGE, perPage = DEFAULT_PAGINATION.PER_PAGE) {
    try {
      // Validate inputs
      if (page < 1 || perPage < 1) {
        throw new Error('Page and perPage must be positive integers');
      }

      const url = buildApiUrl(page, perPage);
      const response = await fetch(url, {
        headers: {
          Accept: "application/json"
        }
      });

      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }

      const data = await response.json();
      return processApiResponse(data);
    } catch (error) {
      console.error('Error fetching files:', error);
      throw error;
    }
  }
}

export default FileRepository;
