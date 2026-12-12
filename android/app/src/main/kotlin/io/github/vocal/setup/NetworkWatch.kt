package io.github.vocal.setup

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Handler
import android.os.Looper
import io.github.vocal.core.Network

class NetworkWatch(private val context: Context, private val onChange: (Network) -> Unit) {
    private val callback = object : ConnectivityManager.NetworkCallback() {
        override fun onCapabilitiesChanged(network: android.net.Network, capabilities: NetworkCapabilities) {
            onChange(
                NetworkReading.of(
                    validated = capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED),
                    unmetered = capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED),
                ),
            )
        }

        override fun onLost(network: android.net.Network) {
            onChange(Network.None)
        }
    }

    fun start() {
        context.getSystemService(ConnectivityManager::class.java)
            .registerDefaultNetworkCallback(callback, Handler(Looper.getMainLooper()))
    }
}
