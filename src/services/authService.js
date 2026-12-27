import axios from 'axios';

const API_TIMEOUT = 10000; // 10 seconds timeout

export const signup = async (userData) => {
  try {
    const response = await axios.post('/api/signup', userData, {
      timeout: API_TIMEOUT,
    });
    return response.data;
  } catch (error) {
    if (error.code === 'ECONNABORTED') {
      throw new Error('Request timed out. Please try again.');
    }
    if (error.response) {
      // Handle server-side errors
      throw new Error(error.response.data.message || 'Signup failed.');
    }
    // Handle network or other errors
    throw new Error('An unexpected error occurred. Please try again.');
  }
};

