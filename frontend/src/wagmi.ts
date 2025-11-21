import { getDefaultConfig } from '@rainbow-me/rainbowkit'

// Define Sepolia testnet manually
const sepolia = {
  id: 11155111,
  name: 'Sepolia',
  nativeCurrency: {
    decimals: 18,
    name: 'Sepolia Ether',
    symbol: 'ETH',
  },
  rpcUrls: {
    default: { http: ['https://sepolia.infura.io/v3/9aa3d95b3bc440fa88ea12eaa4456161'] },
  },
  blockExplorers: {
    default: { name: 'Etherscan', url: 'https://sepolia.etherscan.io' },
  },
  testnet: true,
} as const

export const config = getDefaultConfig({
  appName: 'ArtFlow NFT Marketplace',
  projectId: 'c4f79cc821944d9680842e34466bfbd', // Public demo project ID
  chains: [sepolia as any],
  ssr: false,
})