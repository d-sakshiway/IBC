import { ConnectButton } from '@rainbow-me/rainbowkit';
import { useState } from 'react';
import './App.css';
import MintNFT from './components/MintNFT';

function App() {
  const [currentPage, setCurrentPage] = useState('home');

  return (
    <div className="min-h-screen bg-gray-50">
      {/* Navigation */}
      <nav className="bg-white shadow-sm border-b">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex justify-between items-center h-16">
            <div className="flex items-center space-x-8">
              <h1 className="text-2xl font-bold text-blue-600">ArtFlow</h1>
              <div className="hidden md:flex space-x-6">
                <button 
                  onClick={() => setCurrentPage('home')}
                  className="text-gray-700 hover:text-blue-600"
                >
                  Explore
                </button>
                <button 
                  onClick={() => setCurrentPage('mint')}
                  className="text-gray-700 hover:text-blue-600"
                >
                  Create
                </button>
                <button className="text-gray-700 hover:text-blue-600">Collections</button>
              </div>
            </div>
            <ConnectButton />
          </div>
        </div>
      </nav>

      {/* Conditional Page Rendering */}
      {currentPage === 'mint' ? (
        <div className="py-8">
          <MintNFT />
        </div>
      ) : (
        <>
      {/* Hero Section */}
      <section className="relative bg-gradient-to-r from-blue-600 to-purple-600 text-white">
        <div className="max-w-7xl mx-auto px-4 py-24 sm:px-6 lg:px-8">
          <div className="text-center">
            <h2 className="text-5xl font-bold mb-6">
              Discover, Create & Trade NFTs
            </h2>
            <p className="text-xl mb-8 max-w-2xl mx-auto">
              The premier marketplace for digital art and collectibles on Ethereum
            </p>
            <div className="flex justify-center space-x-4">
              <button className="bg-white text-blue-600 px-8 py-3 rounded-lg font-semibold hover:bg-gray-100">
                Explore NFTs
              </button>
              <button className="border border-white text-white px-8 py-3 rounded-lg font-semibold hover:bg-white hover:text-blue-600">
                Create NFT
              </button>
            </div>
          </div>
        </div>
      </section>

      {/* Stats Section */}
      <section className="py-16 bg-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 md:grid-cols-4 gap-8 text-center">
            <div>
              <div className="text-3xl font-bold text-blue-600">10K+</div>
              <div className="text-gray-600">NFTs Created</div>
            </div>
            <div>
              <div className="text-3xl font-bold text-blue-600">5K+</div>
              <div className="text-gray-600">Artists</div>
            </div>
            <div>
              <div className="text-3xl font-bold text-blue-600">25K+</div>
              <div className="text-gray-600">Sales</div>
            </div>
            <div>
              <div className="text-3xl font-bold text-blue-600">500 ETH</div>
              <div className="text-gray-600">Volume Traded</div>
            </div>
          </div>
        </div>
      </section>

      {/* Featured NFTs */}
      <section className="py-16 bg-gray-50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <h3 className="text-3xl font-bold text-center mb-12">Featured NFTs</h3>
          <div className="grid grid-cols-1 md:grid-cols-3 lg:grid-cols-4 gap-6">
            {[1, 2, 3, 4].map((item) => {
              // Handle mixed file extensions
              const getImageSrc = (num: number): string => {
                return `/nft-samples/nft${num}.jpg`;
              };
              
              return (
              <div key={item} className="bg-white rounded-lg shadow-sm overflow-hidden hover:shadow-lg transition-shadow">
                <img 
                  src={getImageSrc(item)}
                  alt={`Digital Art #${item}`}
                  className="aspect-square object-cover w-full"
                  onError={(e) => {
                    // Fallback to gradient if image not found
                    e.currentTarget.style.display = 'none';
                    const fallback = e.currentTarget.nextElementSibling as HTMLElement;
                    if (fallback) fallback.style.display = 'block';
                  }}
                />
                <div className="aspect-square bg-gradient-to-br from-blue-400 to-purple-500 hidden"></div>
                <div className="p-4">
                  <h4 className="font-semibold mb-1">Digital Art #{item}</h4>
                  <p className="text-gray-600 text-sm mb-3">By Artist {item}</p>
                  <div className="flex justify-between items-center">
                    <span className="font-bold text-blue-600">0.5 ETH</span>
                    <button className="bg-blue-600 text-white px-3 py-1 rounded text-sm hover:bg-blue-700">
                      Buy Now
                    </button>
                  </div>
                </div>
              </div>
            )})}
          </div>
        </div>
      </section>
        </>
      )}
    </div>
  );
}

export default App;
